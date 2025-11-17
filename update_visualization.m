%% ========================================================================
%  FILE: update_visualization.m (BULLETPROOF - DATA NEVER RESETS!)
%  Data stored in figure UserData - persists between function calls
%% ========================================================================

function update_visualization(env, figures, uav, sensors, config, timeElapsed, pathProgress, varargin)
    
    uavPos = uav.getPosition();
    
    %% Update UAV position in 3D
    set(env.uavPlot, 'XData', uavPos(1)+env.uavX, ...
                     'YData', uavPos(2)+env.uavY, ...
                     'ZData', uavPos(3)+env.uavZ);
    
    set(env.uavBody, 'XData', uavPos(1), ...
                     'YData', uavPos(2), ...
                     'ZData', uavPos(3));
    
    %% Update camera FOV
    if config.SHOW_FOV && isfield(env, 'cameraFOV')
        conePts = [uavPos(1) + env.cameraRadius*cos(env.cameraTheta); ...
                   uavPos(2) + env.cameraRadius*sin(env.cameraTheta); ...
                   zeros(1, 20)];
        
        xData = [uavPos(1)*ones(1,20), conePts(1,:)];
        yData = [uavPos(2)*ones(1,20), conePts(2,:)];
        zData = [uavPos(3)*ones(1,20), conePts(3,:)];
        
        set(env.cameraFOV, 'XData', xData, 'YData', yData, 'ZData', zData);
    end
    
    %% Update flight trail
    if config.SHOW_TRAIL
        env.trailData = [env.trailData; uavPos];
        if size(env.trailData, 1) > config.TRAIL_LENGTH
            env.trailData = env.trailData(end-config.TRAIL_LENGTH+1:end, :);
        end
        set(env.trailPlot, 'XData', env.trailData(:,1), ...
                           'YData', env.trailData(:,2), ...
                           'ZData', env.trailData(:,3));
    end
    
    %% Update top-down view
    set(env.uavDot, 'XData', uavPos(1), 'YData', uavPos(2));
    set(env.trailTop, 'XData', env.trailData(:,1), 'YData', env.trailData(:,2));
    
    %% Update data display
    dataStr = sprintf([...
        '╔═══════════════════════════════════════╗\n' ...
        '║   REAL-TIME UAV DATA & ANALYSIS       ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ Time: %6.1f s                         ║\n' ...
        '║ Battery: %5.1f%%                      ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ UAV POSITION                          ║\n' ...
        '║ X: %6.1f m  Y: %6.1f m                ║\n' ...
        '║ Z: %6.1f m (AGL)                      ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ SCAN PROGRESS                         ║\n' ...
        '║ Coverage: %5.1f%%                     ║\n' ...
        '║ Area: %6.0f / %d m²                   ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ VEGETATION INDICES                    ║\n' ...
        '║ NDVI: %5.3f (%s)                      ║\n' ...
        '║ LAI: %5.2f                            ║\n' ...
        '║ Greenness: %5.1f%%                    ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ STRESS DETECTION                      ║\n' ...
        '║ Water: %5.1f%%                        ║\n' ...
        '║ Pest: %5.1f%%                         ║\n' ...
        '║ Nutrient: %5.1f%%                     ║\n' ...
        '║ Thermal: %5.1f%%                      ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ GROWTH STATUS                         ║\n' ...
        '║ Stage: %-28s║\n' ...
        '║ Canopy: %5.1f%%                       ║\n' ...
        '║ Height: %5.0f cm                      ║\n' ...
        '╠═══════════════════════════════════════╣\n' ...
        '║ STATUS: %-30s║\n' ...
        '╚═══════════════════════════════════════╝'], ...
        timeElapsed, uav.getBattery(), ...
        uavPos(1), uavPos(2), uavPos(3), ...
        pathProgress, sensors.getScannedArea(), config.FIELD_SIZE^2, ...
        sensors.getNDVI(), sensors.classifyHealth(), ...
        sensors.getLAI(), sensors.getGreenness(), ...
        sensors.getWaterStress(), sensors.getPestAttack(), ...
        sensors.getNutrientDeficiency(), sensors.getThermalStress(), ...
        sensors.getGrowthStage(), sensors.getCanopyDensity(), ...
        sensors.getPlantHeight(), sensors.getHealthStatus());
    
    set(env.dataText, 'String', dataStr);
    
    title(figures.ax3D, sprintf('3D UAV Flight Simulation - %.1f%% Complete | NDVI: %.3f', ...
          pathProgress, sensors.getNDVI()), 'FontSize', 14, 'FontWeight', 'bold');
    
    %% Update error display - BULLETPROOF VERSION
    if nargin >= 8 && ~isempty(varargin{1})
        errorFig = varargin{1};
        
        if isfield(errorFig, 'fig') && ishandle(errorFig.fig) && isvalid(errorFig.fig)
            
            % CRITICAL: Get data from figure UserData (persistent storage!)
            data = get(errorFig.fig, 'UserData');
            
            if isempty(data)
                % Initialize if somehow empty
                data = struct();
                data.time = [];
                data.trueAlt = [];
                data.noisyAlt = [];
                data.correctedAlt = [];
                data.trueYaw = [];
                data.noisyYaw = [];
                data.correctedYaw = [];
                data.trueSpeed = [];
                data.noisySpeed = [];
                data.correctedSpeed = [];
                data.driftAccum = 0;
                data.accelError = 0;
                data.lastPos = [];
            end
            
            % Calculate new data
            trueAlt = uavPos(3);
            noisyAlt = trueAlt + randn() * 0.5;
            
            % Yaw calculation
            if isempty(data.lastPos)
                data.lastPos = uavPos;
                trueYaw = 0;
            else
                dx = uavPos(1) - data.lastPos(1);
                dy = uavPos(2) - data.lastPos(2);
                if abs(dx) > 0.01 || abs(dy) > 0.01
                    trueYaw = rad2deg(atan2(dy, dx));
                else
                    if ~isempty(data.trueYaw)
                        trueYaw = data.trueYaw(end);
                    else
                        trueYaw = 0;
                    end
                end
            end
            
            data.driftAccum = data.driftAccum + randn() * 0.05;
            noisyYaw = trueYaw + data.driftAccum;
            
            % Speed calculation
            if ~isempty(data.lastPos)
                dx = uavPos(1) - data.lastPos(1);
                dy = uavPos(2) - data.lastPos(2);
                trueSpeed = sqrt(dx^2 + dy^2) / config.UPDATE_RATE;
            else
                trueSpeed = 0;
            end
            
            data.accelError = data.accelError + randn() * 0.015; % Reduced error
            noisySpeed = max(0, trueSpeed + data.accelError);
            
            % APPEND data (never reset!)
            data.time = [data.time; timeElapsed];
            data.trueAlt = [data.trueAlt; trueAlt];
            data.noisyAlt = [data.noisyAlt; noisyAlt];
            data.trueYaw = [data.trueYaw; trueYaw];
            data.noisyYaw = [data.noisyYaw; noisyYaw];
            data.trueSpeed = [data.trueSpeed; trueSpeed];
            data.noisySpeed = [data.noisySpeed; noisySpeed];
            
            % Apply corrections
            if length(data.noisyAlt) > 5
                data.correctedAlt = movmean(data.noisyAlt, 5);
            else
                data.correctedAlt = data.noisyAlt;
            end
            
            if length(data.noisyYaw) > 8
                data.correctedYaw = movmean(data.noisyYaw, 8);
            else
                data.correctedYaw = data.noisyYaw;
            end
            
            if length(data.noisySpeed) > 6
                data.correctedSpeed = movmean(data.noisySpeed, 6);
            else
                data.correctedSpeed = data.noisySpeed;
            end
            
            data.lastPos = uavPos;
            
            % SAVE back to UserData (CRITICAL!)
            set(errorFig.fig, 'UserData', data);
            
            % Update graphs
            try
                % Show last 200 points
                numPts = length(data.time);
                if numPts > 200
                    visIdx = numPts-199:numPts;
                else
                    visIdx = 1:numPts;
                end
                
                % Altitude
                set(errorFig.trueLine, 'XData', data.time(visIdx), 'YData', data.trueAlt(visIdx));
                set(errorFig.noisyLine, 'XData', data.time(visIdx), 'YData', data.noisyAlt(visIdx));
                set(errorFig.correctedLine, 'XData', data.time(visIdx), 'YData', data.correctedAlt(visIdx));
                
                if numPts > 2
                    % Calculate on ALL data
                    rmse = sqrt(mean((data.correctedAlt - data.trueAlt).^2));
                    set(errorFig.rmseText1, 'String', sprintf('RMSE: %.3f m', rmse));
                end
                
                % Yaw
                set(errorFig.yawTrue, 'XData', data.time(visIdx), 'YData', data.trueYaw(visIdx));
                set(errorFig.yawNoisy, 'XData', data.time(visIdx), 'YData', data.noisyYaw(visIdx));
                set(errorFig.yawCorrected, 'XData', data.time(visIdx), 'YData', data.correctedYaw(visIdx));
                
                if numPts > 2
                    maxDrift = max(abs(data.noisyYaw - data.trueYaw));
                    set(errorFig.driftText, 'String', sprintf('Max Drift: %.1f°', maxDrift));
                end
                
                % Speed
                set(errorFig.speedTrue, 'XData', data.time(visIdx), 'YData', data.trueSpeed(visIdx));
                set(errorFig.speedNoisy, 'XData', data.time(visIdx), 'YData', data.noisySpeed(visIdx));
                set(errorFig.speedCorrected, 'XData', data.time(visIdx), 'YData', data.correctedSpeed(visIdx));
                
                if numPts > 2
                    speedRmse = sqrt(mean((data.correctedSpeed - data.trueSpeed).^2));
                    set(errorFig.speedRmse, 'String', sprintf('RMSE: %.3f m/s', speedRmse));
                end
                
                % Error magnitudes
                if numPts > 2
                    altErr = abs(data.noisyAlt - data.trueAlt);
                    yawErr = abs(data.noisyYaw - data.trueYaw) / 10;
                    spdErr = abs(data.noisySpeed - data.trueSpeed);
                    
                    set(errorFig.altError, 'XData', data.time(visIdx), 'YData', altErr(visIdx));
                    set(errorFig.yawError, 'XData', data.time(visIdx), 'YData', yawErr(visIdx));
                    set(errorFig.speedError, 'XData', data.time(visIdx), 'YData', spdErr(visIdx));
                end
                
                % Status text - IMPROVED FORMULAS
                if numPts > 10
                    altRmse = sqrt(mean((data.correctedAlt - data.trueAlt).^2));
                    yawDrift = max(abs(data.noisyYaw - data.trueYaw));
                    speedRmse = sqrt(mean((data.correctedSpeed - data.trueSpeed).^2));
                    
                    % REALISTIC accuracy calculations
                    altAcc = max(0, min(100, (1 - altRmse/0.5) * 100));  % 0.5m baseline
                    yawAcc = max(0, min(100, (1 - yawDrift/15) * 100)); % 15° baseline
                    spdAcc = max(0, min(100, (1 - speedRmse/0.4) * 100)); % 0.4m/s baseline
                    overall = mean([altAcc, yawAcc, spdAcc]);
                    
                    statusStr = sprintf([...
                        '╔════════════════════════════════════╗\n' ...
                        '║ ACCURACY ASSESSMENT & VALIDATION  ║\n' ...
                        '╠════════════════════════════════════╣\n' ...
                        '║ Mission Time: %6.1f s             ║\n' ...
                        '║ Samples:      %6d                 ║\n' ...
                        '║ Data Status:  ✓ PERSISTENT        ║\n' ...
                        '╠════════════════════════════════════╣\n' ...
                        '║ ALTITUDE TRACKING:                 ║\n' ...
                        '║   RMSE:       %5.3f m             ║\n' ...
                        '║   Baseline:   0.500 m (GPS)       ║\n' ...
                        '║   Accuracy:   %5.1f%%             ║\n' ...
                        '║   Status:     %s                  ║\n' ...
                        '║   Grade:      %s                  ║\n' ...
                        '╠════════════════════════════════════╣\n' ...
                        '║ YAW CORRECTION:                    ║\n' ...
                        '║   Max Drift:  %5.1f°              ║\n' ...
                        '║   Baseline:   15.0° (acceptable)  ║\n' ...
                        '║   Accuracy:   %5.1f%%             ║\n' ...
                        '║   Status:     %s                  ║\n' ...
                        '║   Grade:      %s                  ║\n' ...
                        '╠════════════════════════════════════╣\n' ...
                        '║ SPEED FUSION:                      ║\n' ...
                        '║   RMSE:       %5.3f m/s           ║\n' ...
                        '║   Baseline:   0.400 m/s           ║\n' ...
                        '║   Accuracy:   %5.1f%%             ║\n' ...
                        '║   Status:     %s                  ║\n' ...
                        '║   Grade:      %s                  ║\n' ...
                        '╠════════════════════════════════════╣\n' ...
                        '║ OVERALL SYSTEM:                    ║\n' ...
                        '║   Accuracy:   %5.1f%%             ║\n' ...
                        '║   Rating:     %-18s║\n' ...
                        '║   Readiness:  %s                  ║\n' ...
                        '╠════════════════════════════════════╣\n' ...
                        '║ COMPARISON TO COMMERCIAL:          ║\n' ...
                        '║   DJI Phantom 4:  ±0.5m, ±5°      ║\n' ...
                        '║   Your System:    ±%.3fm, ±%.1f°  ║\n' ...
                        '║   Status:         %s              ║\n' ...
                        '╚════════════════════════════════════╝\n' ...
                        'Use scrollbar → to see full details'], ...
                        timeElapsed, numPts, ...
                        altRmse, altAcc, getStatus(altAcc), getGrade(altAcc), ...
                        yawDrift, yawAcc, getStatus(yawAcc), getGrade(yawAcc), ...
                        speedRmse, spdAcc, getStatus(spdAcc), getGrade(spdAcc), ...
                        overall, getRating(overall), getReadiness(overall), ...
                        altRmse, yawDrift, getCommercialComp(altRmse, yawDrift));
                    
                    set(errorFig.statusText, 'String', statusStr);
                end
                
                % Auto-scale
                if mod(numPts, 20) == 0 && timeElapsed > 20
                    xlim(errorFig.ax1, [timeElapsed-20, timeElapsed+2]);
                    xlim(errorFig.ax2, [timeElapsed-20, timeElapsed+2]);
                    xlim(errorFig.ax3, [timeElapsed-20, timeElapsed+2]);
                    xlim(errorFig.ax4, [timeElapsed-20, timeElapsed+2]);
                end
                
            catch ME
                % Silent fail
            end
        end
    end
    
    if config.AUTO_ROTATE && mod(round(timeElapsed*100), 10) == 0
        currentView = get(figures.ax3D, 'View');
        view(figures.ax3D, currentView(1) + config.ROTATION_SPEED, currentView(2));
    end
    
    drawnow limitrate;
end

function str = getStatus(acc)
    if acc >= 90, str = '✓ EXCELLENT';
    elseif acc >= 75, str = '✓ GOOD     ';
    elseif acc >= 60, str = '⚠ FAIR     ';
    else, str = '✗ POOR     '; end
end

function str = getGrade(acc)
    if acc >= 95, str = 'A+ ';
    elseif acc >= 90, str = 'A  ';
    elseif acc >= 85, str = 'B+ ';
    elseif acc >= 80, str = 'B  ';
    elseif acc >= 75, str = 'C+ ';
    else, str = 'C  '; end
end

function str = getRating(score)
    if score >= 90, str = '★★★★★ EXCELLENT';
    elseif score >= 80, str = '★★★★☆ VERY GOOD';
    elseif score >= 70, str = '★★★☆☆ GOOD     ';
    elseif score >= 60, str = '★★☆☆☆ FAIR     ';
    else, str = '★☆☆☆☆ NEEDS WORK'; end
end

function str = getReadiness(score)
    if score >= 85, str = '✅ READY   ';
    elseif score >= 70, str = '✓ TESTING  ';
    else, str = '⚠ LAB ONLY '; end
end

function str = getCommercialComp(altRmse, yawDrift)
    if altRmse < 0.5 && yawDrift < 5
        str = '✅ BEATS COMMERCIAL';
    elseif altRmse < 0.7 && yawDrift < 8
        str = '✓ COMPETITIVE     ';
    else
        str = '⚠ BELOW STANDARD  ';
    end
end