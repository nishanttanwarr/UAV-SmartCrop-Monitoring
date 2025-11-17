%% ========================================================================
%  FILE: run_simulation_with_transit_v2.m (MODIFIED VERSION)
%  Main simulation with ERROR DATA COLLECTION for graphs
%% ========================================================================

function [totalTime, env] = run_simulation_with_transit(config, env, figures, flightPath, uav, sensors)
    % Complete mission simulation with error data collection
    
    missionStartTime = tic;
    
    % Initialize data collection arrays
    timeData = [];
    positionData = [];
    
    %% PHASE 1: TAKEOFF
    [takeoffTime, env, t1, p1] = simulate_transit('takeoff', config, env, figures, uav, []);
    timeData = [timeData; t1];
    positionData = [positionData; p1];
    
    %% PHASE 2: TRANSIT TO FIELD
    startPos = get_field_start_position(config);
    [transitTime, env, t2, p2] = simulate_transit('transit_to_field', config, env, figures, uav, startPos);
    timeData = [timeData; t2 + timeData(end)];
    positionData = [positionData; p2];
    
    %% PHASE 3: FIELD SCANNING
    fprintf('📷 SCANNING FIELD #%d\n', config.SELECTED_FIELD);
    fprintf('   Mission: 100%%%% Coverage\n');
    fprintf('   Weather: %s, Wind: %.1fm/s, Temp: %.1f°C\n\n', ...
            config.WEATHER_TYPE, config.WIND_SPEED, config.TEMPERATURE);
    
    [scanTime, finalCoverage, t3, p3] = run_field_scan(config, env, figures, flightPath, uav, sensors);
    timeData = [timeData; t3 + timeData(end)];
    positionData = [positionData; p3];
    
    %% PHASE 4: RETURN TO BASE
    [returnTime, env, t4, p4] = simulate_transit('return_to_base', config, env, figures, uav, []);
    timeData = [timeData; t4 + timeData(end)];
    positionData = [positionData; p4];
    
    %% GENERATE ERROR ANALYSIS GRAPHS
    fprintf('\n📊 Generating Error Analysis Graphs...\n');
    try
        generate_error_analysis_graphs(config, uav, timeData, positionData);
        fprintf('✅ Error analysis complete!\n\n');
    catch ME
        fprintf('⚠️  Warning: Could not generate error graphs: %s\n\n', ME.message);
    end
    
    %% MISSION COMPLETE
    totalTime = toc(missionStartTime);
    
    fprintf('\n╔═══════════════════════════════════════════════════╗\n');
    fprintf('║         MISSION SUMMARY                           ║\n');
    fprintf('╠═══════════════════════════════════════════════════╣\n');
    fprintf('║ TOTAL MISSION:    %6.1f seconds                  ║\n', totalTime);
    fprintf('║ Coverage:         %6.2f%%                        ║\n', finalCoverage);
    fprintf('║ Battery:          %6.1f%% remaining              ║\n', uav.getBattery());
    fprintf('╚═══════════════════════════════════════════════════╝\n');
    
    % Generate final report
    generate_final_report(config, uav, sensors, totalTime, finalCoverage);
end

%% Field Scanning Function (MODIFIED)
function [scanTime, finalCoverage, timeData, positionData] = run_field_scan(config, env, figures, flightPath, uav, sensors)
    % Set crop health map for sensors
    sensors.setCropHealthMap(env.cropHealth);
    
    % Initialize scanning variables
    pathIndex = 1;
    pathResolution = size(flightPath, 1);
    startTime = tic;
    timeElapsed = 0;
    coverageAchieved = false;
    
    % Data collection
    timeData = [];
    positionData = [];
    
    uav.setStatus('🔍 SCANNING');
    
    %% Main Scanning Loop
    while pathIndex <= pathResolution
        
        % Update elapsed time
        timeElapsed = toc(startTime);
        
        % Collect data
        timeData = [timeData; timeElapsed];
        positionData = [positionData; uav.getPosition()];
        
        % Check for critical battery
        if uav.getBattery() < 10
            fprintf('🔴 CRITICAL BATTERY LEVEL! Aborting scan...\n');
            currentCoverage = (sensors.getScannedArea() / (config.FIELD_SIZE^2)) * 100;
            fprintf('   Coverage achieved: %.2f%%\n', currentCoverage);
            break;
        end
        
        % Calculate progress
        pathProgress = (pathIndex / pathResolution) * 100;
        
        % Get target position from flight path
        targetPos = flightPath(pathIndex, :);
        
        % Move UAV towards target
        uav.moveTo(targetPos, config.UPDATE_RATE);
        
        % Apply wind drift during scanning
        if config.WIND_ENABLED
            windEffect = apply_wind_drift(config);
            uav.position = uav.position + windEffect;
        end
        
        % Update battery with weather impact
        weatherDrain = calculate_weather_impact(config);
        uav.battery = uav.battery - (config.BATTERY_DRAIN_RATE + weatherDrain) * config.UPDATE_RATE;
        uav.battery = max(0, min(100, uav.battery));
        
        % Perform sensor scan
        sensors.scan(uav.getPosition(), pathProgress);
        
        % Check for 100% coverage achievement
        currentCoverage = (sensors.getScannedArea() / (config.FIELD_SIZE^2)) * 100;
        
        if currentCoverage >= 100 && ~coverageAchieved
            coverageAchieved = true;
            fprintf('\n🎯 100%%%% COVERAGE ACHIEVED!\n');
            fprintf('   Time: %.1f seconds\n', timeElapsed);
            fprintf('   Completing final pass...\n\n');
        end
        
        % Update status based on conditions
        if uav.getBattery() < config.LOW_BATTERY_WARNING
            uav.setStatus('⚠️ LOW BATTERY');
        elseif currentCoverage >= 100
            uav.setStatus('✓ 100% COVERAGE');
        elseif sensors.getDiseasePercentage() > config.DISEASE_ALERT_THRESHOLD
            uav.setStatus('⚠️ DISEASE ALERT');
        else
            uav.setStatus('🔍 SCANNING');
        end
        
        % Update visualization
        update_visualization(env, figures, uav, sensors, config, timeElapsed, pathProgress);
        
        % Control simulation speed
        pause(config.UPDATE_RATE);
        
        % Advance to next waypoint
        stepSize = ceil(config.UAV_SPEED * config.UPDATE_RATE / ...
                       (config.FIELD_SIZE / pathResolution));
        pathIndex = pathIndex + stepSize;
    end
    
    scanTime = toc(startTime);
    finalCoverage = (sensors.getScannedArea() / (config.FIELD_SIZE^2)) * 100;
    
    fprintf('   ✓ Scanning complete\n');
    fprintf('   Coverage: %.2f%%\n', finalCoverage);
    fprintf('   Battery used: %.1f%%\n\n', config.INITIAL_BATTERY - uav.getBattery());
end

%% Helper: Apply Wind Drift
function windEffect = apply_wind_drift(config)
    windDir = deg2rad(config.WIND_DIRECTION);
    windX = config.WIND_SPEED * cos(windDir) * 0.02;
    windY = config.WIND_SPEED * sin(windDir) * 0.02;
    
    % Add turbulence
    turbX = (rand() - 0.5) * config.TURBULENCE_FACTOR * 0.1;
    turbY = (rand() - 0.5) * config.TURBULENCE_FACTOR * 0.1;
    
    windEffect = [windX + turbX, windY + turbY, 0];
end

%% Helper: Calculate Weather Impact on Battery
function weatherDrain = calculate_weather_impact(config)
    % Base wind drain
    windDrain = config.WIND_SPEED * config.WIND_BATTERY_IMPACT;
    
    % Temperature impact (optimal is 20-25°C)
    tempDiff = abs(config.TEMPERATURE - 22.5);
    tempDrain = tempDiff * 0.005; % 0.5% per 10°C difference
    
    % Humidity impact (high humidity = more drag)
    humidityDrain = (config.HUMIDITY - 50) * 0.001; % Small effect
    
    % Air density impact
    densityFactor = config.AIR_DENSITY / 1.225;
    densityDrain = (1 - densityFactor) * 0.02;
    
    weatherDrain = windDrain + tempDrain + max(0, humidityDrain) + densityDrain;
end