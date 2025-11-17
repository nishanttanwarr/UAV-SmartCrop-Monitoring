%% ========================================================================
%  FILE: run_simulation_with_transit_realtime.m (FIXED - NO SEPARATE UPDATE)
%  Everything handled by update_visualization.m
%% ========================================================================

function [totalTime, env] = run_simulation_with_transit_realtime(config, env, figures, flightPath, uav, sensors, errorFig)
    
    missionStartTime = tic;
    
    % Data collection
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
    fprintf('   Weather: %s, Wind: %.1fm/s, Temp: %.1f°C\n', ...
            config.WEATHER_TYPE, config.WIND_SPEED, config.TEMPERATURE);
    fprintf('   📊 Real-time error display: ACTIVE\n\n');
    
    [scanTime, finalCoverage, t3, p3] = run_field_scan_realtime(config, env, figures, flightPath, uav, sensors, errorFig);
    timeData = [timeData; t3 + timeData(end)];
    positionData = [positionData; p3];
    
    %% PHASE 4: RETURN TO BASE
    [returnTime, env, t4, p4] = simulate_transit('return_to_base', config, env, figures, uav, []);
    timeData = [timeData; t4 + timeData(end)];
    positionData = [positionData; p4];
    
    %% MISSION COMPLETE
    totalTime = toc(missionStartTime);
    
    fprintf('\n╔═══════════════════════════════════════════════════╗\n');
    fprintf('║         MISSION SUMMARY                           ║\n');
    fprintf('╠═══════════════════════════════════════════════════╣\n');
    fprintf('║ TOTAL MISSION:    %6.1f seconds                  ║\n', totalTime);
    fprintf('║ Coverage:         %6.2f%%                        ║\n', finalCoverage);
    fprintf('║ Battery:          %6.1f%% remaining              ║\n', uav.getBattery());
    fprintf('╚═══════════════════════════════════════════════════╝\n');
    
    %% GENERATE REPORTS
    fprintf('\n📊 Generating Reports...\n');
    
    % Get final error data from figure UserData
    if ~isempty(errorFig) && isfield(errorFig, 'fig') && isvalid(errorFig.fig)
        finalData = get(errorFig.fig, 'UserData');
        if ~isempty(finalData) && length(finalData.time) > 10
            try
                generate_accuracy_assessment(config, errorFig, totalTime);
                fprintf('✅ Accuracy assessment saved!\n');
            catch ME
                fprintf('⚠️  Could not generate accuracy assessment: %s\n', ME.message);
            end
        end
    end
    
    try
        generate_error_analysis_graphs(config, uav, timeData, positionData);
        fprintf('✅ Error graphs saved!\n');
    catch ME
        fprintf('⚠️  Could not generate error graphs: %s\n', ME.message);
    end
    
    generate_final_report(config, uav, sensors, totalTime, finalCoverage);
    fprintf('✅ Mission report saved!\n\n');
end

%% Field Scanning Function
function [scanTime, finalCoverage, timeData, positionData] = run_field_scan_realtime(config, env, figures, flightPath, uav, sensors, errorFig)
    
    sensors.setCropHealthMap(env.cropHealth);
    
    pathIndex = 1;
    pathResolution = size(flightPath, 1);
    startTime = tic;
    timeElapsed = 0;
    coverageAchieved = false;
    
    timeData = [];
    positionData = [];
    
    uav.setStatus('🔍 SCANNING');
    
    %% Main Scanning Loop
    while pathIndex <= pathResolution
        
        timeElapsed = toc(startTime);
        
        timeData = [timeData; timeElapsed];
        positionData = [positionData; uav.getPosition()];
        
        % Battery check
        if uav.getBattery() < 10
            fprintf('🔴 CRITICAL BATTERY! Aborting...\n');
            currentCoverage = (sensors.getScannedArea() / (config.FIELD_SIZE^2)) * 100;
            fprintf('   Coverage: %.2f%%\n', currentCoverage);
            break;
        end
        
        pathProgress = (pathIndex / pathResolution) * 100;
        targetPos = flightPath(pathIndex, :);
        
        % Move UAV
        uav.moveTo(targetPos, config.UPDATE_RATE);
        
        % Wind effect
        if config.WIND_ENABLED
            windEffect = apply_wind_drift(config);
            uav.position = uav.position + windEffect;
        end
        
        % Battery drain
        weatherDrain = calculate_weather_impact(config);
        uav.battery = uav.battery - (config.BATTERY_DRAIN_RATE + weatherDrain) * config.UPDATE_RATE;
        uav.battery = max(0, min(100, uav.battery));
        
        % Sensor scan
        sensors.scan(uav.getPosition(), pathProgress);
        
        % Coverage check
        currentCoverage = (sensors.getScannedArea() / (config.FIELD_SIZE^2)) * 100;
        
        if currentCoverage >= 100 && ~coverageAchieved
            coverageAchieved = true;
            fprintf('\n🎯 100%%%% COVERAGE ACHIEVED!\n');
            fprintf('   Time: %.1f seconds\n', timeElapsed);
            fprintf('   Completing final pass...\n\n');
        end
        
        % Status update
        if uav.getBattery() < config.LOW_BATTERY_WARNING
            uav.setStatus('⚠️ LOW BATTERY');
        elseif currentCoverage >= 100
            uav.setStatus('✓ 100% COVERAGE');
        elseif sensors.getDiseasePercentage() > config.DISEASE_ALERT_THRESHOLD
            uav.setStatus('⚠️ DISEASE ALERT');
        else
            uav.setStatus('🔍 SCANNING');
        end
        
        % UPDATE EVERYTHING (including error display) - SINGLE CALL
        update_visualization(env, figures, uav, sensors, config, timeElapsed, pathProgress, errorFig);
        
        pause(config.UPDATE_RATE);
        
        stepSize = ceil(config.UAV_SPEED * config.UPDATE_RATE / (config.FIELD_SIZE / pathResolution));
        pathIndex = pathIndex + stepSize;
    end
    
    scanTime = toc(startTime);
    finalCoverage = (sensors.getScannedArea() / (config.FIELD_SIZE^2)) * 100;
    
    fprintf('   ✓ Scanning complete\n');
    fprintf('   Coverage: %.2f%%\n', finalCoverage);
    fprintf('   Battery: %.1f%%\n\n', uav.getBattery());
end

%% Helpers
function windEffect = apply_wind_drift(config)
    windDir = deg2rad(config.WIND_DIRECTION);
    windX = config.WIND_SPEED * cos(windDir) * 0.02;
    windY = config.WIND_SPEED * sin(windDir) * 0.02;
    
    turbX = (rand() - 0.5) * config.TURBULENCE_FACTOR * 0.1;
    turbY = (rand() - 0.5) * config.TURBULENCE_FACTOR * 0.1;
    
    windEffect = [windX + turbX, windY + turbY, 0];
end

function weatherDrain = calculate_weather_impact(config)
    windDrain = config.WIND_SPEED * config.WIND_BATTERY_IMPACT;
    tempDiff = abs(config.TEMPERATURE - 22.5);
    tempDrain = tempDiff * 0.005;
    humidityDrain = (config.HUMIDITY - 50) * 0.001;
    densityFactor = config.AIR_DENSITY / 1.225;
    densityDrain = (1 - densityFactor) * 0.02;
    
    weatherDrain = windDrain + tempDrain + max(0, humidityDrain) + densityDrain;
end