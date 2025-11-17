%% ========================================================================
%  STANDALONE TEST - Verifies error display works
%  Run this FIRST to check if graphs work!
%% ========================================================================

clear all; close all; clc;

fprintf('\n🧪 TESTING ERROR DISPLAY SYSTEM...\n\n');

%% Create error display
errorFig = create_realtime_error_display();

if isempty(errorFig)
    fprintf('❌ Failed to create error display!\n');
    return;
end

fprintf('✓ Error display created\n');
fprintf('✓ Starting test simulation...\n\n');

%% Simulate data for 10 seconds
for t = 0:0.1:10
    
    % Simulate altitude (climbing from 0 to 20m)
    trueAlt = t * 2;
    noisyAlt = trueAlt + randn() * 0.5;
    
    % Store data
    errorFig.data.time = [errorFig.data.time; t];
    errorFig.data.trueAlt = [errorFig.data.trueAlt; trueAlt];
    errorFig.data.noisyAlt = [errorFig.data.noisyAlt; noisyAlt];
    
    % Correct altitude
    if length(errorFig.data.noisyAlt) > 5
        correctedAlt = movmean(errorFig.data.noisyAlt, 5);
    else
        correctedAlt = errorFig.data.noisyAlt;
    end
    errorFig.data.correctedAlt = correctedAlt;
    
    % Simulate yaw (turning)
    trueYaw = sin(t) * 45;
    errorFig.data.driftAccum = errorFig.data.driftAccum + randn() * 0.05;
    noisyYaw = trueYaw + errorFig.data.driftAccum;
    
    errorFig.data.trueYaw = [errorFig.data.trueYaw; trueYaw];
    errorFig.data.noisyYaw = [errorFig.data.noisyYaw; noisyYaw];
    
    if length(errorFig.data.noisyYaw) > 8
        correctedYaw = movmean(errorFig.data.noisyYaw, 8);
    else
        correctedYaw = errorFig.data.noisyYaw;
    end
    errorFig.data.correctedYaw = correctedYaw;
    
    % Simulate speed (accelerating)
    trueSpeed = min(5, t * 0.5);
    errorFig.data.accelError = errorFig.data.accelError + randn() * 0.02;
    noisySpeed = max(0, trueSpeed + errorFig.data.accelError);
    
    errorFig.data.trueSpeed = [errorFig.data.trueSpeed; trueSpeed];
    errorFig.data.noisySpeed = [errorFig.data.noisySpeed; noisySpeed];
    
    if length(errorFig.data.noisySpeed) > 6
        correctedSpeed = movmean(errorFig.data.noisySpeed, 6);
    else
        correctedSpeed = errorFig.data.noisySpeed;
    end
    errorFig.data.correctedSpeed = correctedSpeed;
    
    %% UPDATE GRAPHS
    try
        % Altitude
        set(errorFig.trueLine, 'XData', errorFig.data.time, 'YData', errorFig.data.trueAlt);
        set(errorFig.noisyLine, 'XData', errorFig.data.time, 'YData', errorFig.data.noisyAlt);
        set(errorFig.correctedLine, 'XData', errorFig.data.time, 'YData', errorFig.data.correctedAlt);
        
        if length(errorFig.data.trueAlt) > 2
            rmse = sqrt(mean((errorFig.data.correctedAlt - errorFig.data.trueAlt).^2));
            set(errorFig.rmseText1, 'String', sprintf('RMSE: %.3f m', rmse));
        end
        
        % Yaw
        set(errorFig.yawTrue, 'XData', errorFig.data.time, 'YData', errorFig.data.trueYaw);
        set(errorFig.yawNoisy, 'XData', errorFig.data.time, 'YData', errorFig.data.noisyYaw);
        set(errorFig.yawCorrected, 'XData', errorFig.data.time, 'YData', errorFig.data.correctedYaw);
        
        if length(errorFig.data.trueYaw) > 2
            maxDrift = max(abs(errorFig.data.noisyYaw - errorFig.data.trueYaw));
            set(errorFig.driftText, 'String', sprintf('Drift: %.1f°', maxDrift));
        end
        
        % Speed
        set(errorFig.speedTrue, 'XData', errorFig.data.time, 'YData', errorFig.data.trueSpeed);
        set(errorFig.speedNoisy, 'XData', errorFig.data.time, 'YData', errorFig.data.noisySpeed);
        set(errorFig.speedCorrected, 'XData', errorFig.data.time, 'YData', errorFig.data.correctedSpeed);
        
        if length(errorFig.data.trueSpeed) > 2
            speedRmse = sqrt(mean((errorFig.data.correctedSpeed - errorFig.data.trueSpeed).^2));
            set(errorFig.speedRmse, 'String', sprintf('RMSE: %.3f m/s', speedRmse));
        end
        
        % Error magnitudes
        if length(errorFig.data.time) > 2
            altErr = abs(errorFig.data.noisyAlt - errorFig.data.trueAlt);
            yawErr = abs(errorFig.data.noisyYaw - errorFig.data.trueYaw) / 10;
            spdErr = abs(errorFig.data.noisySpeed - errorFig.data.trueSpeed);
            
            set(errorFig.altError, 'XData', errorFig.data.time, 'YData', altErr);
            set(errorFig.yawError, 'XData', errorFig.data.time, 'YData', yawErr);
            set(errorFig.speedError, 'XData', errorFig.data.time, 'YData', spdErr);
        end
        
        % Status text
        if length(errorFig.data.time) > 5
            altRmse = sqrt(mean((errorFig.data.correctedAlt - errorFig.data.trueAlt).^2));
            yawDrift = max(abs(errorFig.data.noisyYaw - errorFig.data.trueYaw));
            speedRmse = sqrt(mean((errorFig.data.correctedSpeed - errorFig.data.trueSpeed).^2));
            
            altAcc = max(0, (1 - altRmse/0.5) * 100);
            yawAcc = max(0, (1 - yawDrift/20) * 100);
            spdAcc = max(0, (1 - speedRmse/0.5) * 100);
            overall = mean([altAcc, yawAcc, spdAcc]);
            
            statusStr = sprintf([...
                '╔════════════════════════════════════╗\n' ...
                '║  TEST MODE - LIVE UPDATE           ║\n' ...
                '╠════════════════════════════════════╣\n' ...
                '║ Time:     %6.1f s                 ║\n' ...
                '║ Samples:  %6d                     ║\n' ...
                '╠════════════════════════════════════╣\n' ...
                '║ ALTITUDE:                          ║\n' ...
                '║   RMSE:     %5.3f m               ║\n' ...
                '║   Accuracy: %5.1f%%               ║\n' ...
                '║   Status:   %s                    ║\n' ...
                '╠════════════════════════════════════╣\n' ...
                '║ YAW:                               ║\n' ...
                '║   Drift:    %5.1f°                ║\n' ...
                '║   Accuracy: %5.1f%%               ║\n' ...
                '║   Status:   %s                    ║\n' ...
                '╠════════════════════════════════════╣\n' ...
                '║ SPEED:                             ║\n' ...
                '║   RMSE:     %5.3f m/s             ║\n' ...
                '║   Accuracy: %5.1f%%               ║\n' ...
                '║   Status:   %s                    ║\n' ...
                '╠════════════════════════════════════╣\n' ...
                '║ OVERALL:                           ║\n' ...
                '║   Accuracy: %5.1f%%               ║\n' ...
                '║   Rating:   %-18s ║\n' ...
                '╚════════════════════════════════════╝'], ...
                t, length(errorFig.data.time), ...
                altRmse, altAcc, getStatus(altAcc), ...
                yawDrift, yawAcc, getStatus(yawAcc), ...
                speedRmse, spdAcc, getStatus(spdAcc), ...
                overall, getRating(overall));
            
            set(errorFig.statusText, 'String', statusStr);
        end
        
        % Auto-scale
        if t > 5
            xlim(errorFig.ax1, [t-10, t+1]);
            xlim(errorFig.ax2, [t-10, t+1]);
            xlim(errorFig.ax3, [t-10, t+1]);
            xlim(errorFig.ax4, [t-10, t+1]);
        end
        
        drawnow;
        
    catch ME
        fprintf('❌ Update failed at t=%.1f: %s\n', t, ME.message);
        return;
    end
    
    pause(0.05); % Simulate real-time
end

fprintf('\n✅ TEST COMPLETE!\n');
fprintf('If you see graphs with data, the system works!\n\n');
fprintf('Final Metrics:\n');
fprintf('  Altitude RMSE: %.3f m\n', rmse);
fprintf('  Yaw Drift:     %.1f°\n', maxDrift);
fprintf('  Speed RMSE:    %.3f m/s\n', speedRmse);
fprintf('  Overall:       %.1f%% accuracy\n\n', overall);

function str = getStatus(acc)
    if acc >= 90
        str = '✓ EXCELLENT';
    elseif acc >= 75
        str = '✓ GOOD     ';
    else
        str = '⚠ FAIR     ';
    end
end

function str = getRating(score)
    if score >= 90
        str = '★★★★★ EXCELLENT';
    elseif score >= 80
        str = '★★★★☆ VERY GOOD';
    elseif score >= 70
        str = '★★★☆☆ GOOD     ';
    else
        str = '★★☆☆☆ FAIR     ';
    end
end