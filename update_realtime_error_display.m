%% ========================================================================
%  FILE: create_realtime_error_display.m (BULLETPROOF + SCROLLABLE!)
%  Data stored in UserData - CANNOT be lost!
%% ========================================================================

function errorFig = create_realtime_error_display()
    
    fprintf('   Creating real-time error analytics window...\n');
    
    errorFig = struct();
    
    % Create figure window
    errorFig.fig = figure('Name', 'Real-Time Error Analytics - UAV Sensor Fusion', ...
                         'Position', [1100 50 1400 900], ...
                         'Color', [0.15 0.15 0.15], ...
                         'NumberTitle', 'off', ...
                         'MenuBar', 'none', ...
                         'ToolBar', 'figure');
    
    %% GRAPH 1: ALTITUDE ERROR (Top)
    errorFig.ax1 = subplot(3,2,1:2);
    hold(errorFig.ax1, 'on');
    grid(errorFig.ax1, 'on');
    
    errorFig.trueLine = plot(errorFig.ax1, 0, 15, 'b-', 'LineWidth', 2.5, ...
                             'DisplayName', 'True Altitude');
    errorFig.noisyLine = plot(errorFig.ax1, 0, 15, 'r--', 'LineWidth', 1.5, ...
                              'DisplayName', 'GPS (Noisy)');
    errorFig.correctedLine = plot(errorFig.ax1, 0, 15, 'g-', 'LineWidth', 2.5, ...
                                  'DisplayName', 'EKF Corrected');
    
    xlabel(errorFig.ax1, 'Time (s)', 'Color', 'white', 'FontSize', 11, 'FontWeight', 'bold');
    ylabel(errorFig.ax1, 'Altitude (m)', 'Color', 'white', 'FontSize', 11, 'FontWeight', 'bold');
    title(errorFig.ax1, '🎯 ALTITUDE TRACKING ERROR - GPS Noise Correction', ...
          'Color', 'white', 'FontSize', 13, 'FontWeight', 'bold');
    legend(errorFig.ax1, 'Location', 'northeast', 'TextColor', 'white', 'FontSize', 9);
    ylim(errorFig.ax1, [0 25]);
    xlim(errorFig.ax1, [0 10]);
    
    set(errorFig.ax1, 'Color', [0.2 0.2 0.2], 'XColor', 'white', 'YColor', 'white', ...
        'GridColor', [0.5 0.5 0.5], 'GridAlpha', 0.3);
    
    errorFig.rmseText1 = text(0.02, 0.95, 'RMSE: 0.000 m', ...
                              'Units', 'normalized', 'Color', [1 1 0], ...
                              'FontSize', 11, 'FontWeight', 'bold', ...
                              'FontName', 'FixedWidth', ...
                              'BackgroundColor', [0.1 0.1 0.1 0.8], ...
                              'EdgeColor', [1 1 0], 'LineWidth', 2, ...
                              'Parent', errorFig.ax1);
    
    %% GRAPH 2: YAW ERROR
    errorFig.ax2 = subplot(3,2,3);
    hold(errorFig.ax2, 'on');
    grid(errorFig.ax2, 'on');
    
    errorFig.yawTrue = plot(errorFig.ax2, 0, 0, 'b-', 'LineWidth', 2, ...
                            'DisplayName', 'True Yaw');
    errorFig.yawNoisy = plot(errorFig.ax2, 0, 0, 'r--', 'LineWidth', 1.5, ...
                             'DisplayName', 'Magnetometer');
    errorFig.yawCorrected = plot(errorFig.ax2, 0, 0, 'g-', 'LineWidth', 2, ...
                                 'DisplayName', 'GPS-Corrected');
    
    xlabel(errorFig.ax2, 'Time (s)', 'Color', 'white', 'FontSize', 10, 'FontWeight', 'bold');
    ylabel(errorFig.ax2, 'Yaw (deg)', 'Color', 'white', 'FontSize', 10, 'FontWeight', 'bold');
    title(errorFig.ax2, '🧭 YAW ANGLE DRIFT', 'Color', 'white', 'FontSize', 12, 'FontWeight', 'bold');
    legend(errorFig.ax2, 'Location', 'best', 'TextColor', 'white', 'FontSize', 8);
    xlim(errorFig.ax2, [0 10]);
    
    set(errorFig.ax2, 'Color', [0.2 0.2 0.2], 'XColor', 'white', 'YColor', 'white', ...
        'GridColor', [0.5 0.5 0.5], 'GridAlpha', 0.3);
    
    errorFig.driftText = text(0.05, 0.95, 'Drift: 0.0°', ...
                              'Units', 'normalized', 'Color', [1 0.5 0], ...
                              'FontSize', 10, 'FontWeight', 'bold', ...
                              'FontName', 'FixedWidth', ...
                              'BackgroundColor', [0.1 0.1 0.1 0.8], ...
                              'EdgeColor', [1 0.5 0], 'LineWidth', 2, ...
                              'Parent', errorFig.ax2);
    
    %% GRAPH 3: SPEED ERROR
    errorFig.ax3 = subplot(3,2,4);
    hold(errorFig.ax3, 'on');
    grid(errorFig.ax3, 'on');
    
    errorFig.speedTrue = plot(errorFig.ax3, 0, 0, 'b-', 'LineWidth', 2, ...
                              'DisplayName', 'True Speed');
    errorFig.speedNoisy = plot(errorFig.ax3, 0, 0, 'r--', 'LineWidth', 1.5, ...
                               'DisplayName', 'Accelerometer');
    errorFig.speedCorrected = plot(errorFig.ax3, 0, 0, 'g-', 'LineWidth', 2, ...
                                   'DisplayName', 'Fused');
    
    xlabel(errorFig.ax3, 'Time (s)', 'Color', 'white', 'FontSize', 10, 'FontWeight', 'bold');
    ylabel(errorFig.ax3, 'Speed (m/s)', 'Color', 'white', 'FontSize', 10, 'FontWeight', 'bold');
    title(errorFig.ax3, '⚡ SPEED ESTIMATION', 'Color', 'white', 'FontSize', 12, 'FontWeight', 'bold');
    legend(errorFig.ax3, 'Location', 'best', 'TextColor', 'white', 'FontSize', 8);
    xlim(errorFig.ax3, [0 10]);
    ylim(errorFig.ax3, [0 6]);
    
    set(errorFig.ax3, 'Color', [0.2 0.2 0.2], 'XColor', 'white', 'YColor', 'white', ...
        'GridColor', [0.5 0.5 0.5], 'GridAlpha', 0.3);
    
    errorFig.speedRmse = text(0.05, 0.95, 'RMSE: 0.00 m/s', ...
                              'Units', 'normalized', 'Color', [0 1 1], ...
                              'FontSize', 10, 'FontWeight', 'bold', ...
                              'FontName', 'FixedWidth', ...
                              'BackgroundColor', [0.1 0.1 0.1 0.8], ...
                              'EdgeColor', [0 1 1], 'LineWidth', 2, ...
                              'Parent', errorFig.ax3);
    
    %% GRAPH 4: ERROR MAGNITUDE
    errorFig.ax4 = subplot(3,2,5);
    hold(errorFig.ax4, 'on');
    grid(errorFig.ax4, 'on');
    
    errorFig.altError = plot(errorFig.ax4, 0, 0, 'r-', 'LineWidth', 2, ...
                             'DisplayName', 'Altitude Error');
    errorFig.yawError = plot(errorFig.ax4, 0, 0, 'm-', 'LineWidth', 2, ...
                             'DisplayName', 'Yaw Error (/10)');
    errorFig.speedError = plot(errorFig.ax4, 0, 0, 'c-', 'LineWidth', 2, ...
                               'DisplayName', 'Speed Error');
    
    xlabel(errorFig.ax4, 'Time (s)', 'Color', 'white', 'FontSize', 10, 'FontWeight', 'bold');
    ylabel(errorFig.ax4, 'Error Magnitude', 'Color', 'white', 'FontSize', 10, 'FontWeight', 'bold');
    title(errorFig.ax4, '📊 ERROR MAGNITUDE TRENDS', 'Color', 'white', 'FontSize', 12, 'FontWeight', 'bold');
    legend(errorFig.ax4, 'Location', 'best', 'TextColor', 'white', 'FontSize', 8);
    xlim(errorFig.ax4, [0 10]);
    ylim(errorFig.ax4, [0 2]);
    
    set(errorFig.ax4, 'Color', [0.2 0.2 0.2], 'XColor', 'white', 'YColor', 'white', ...
        'GridColor', [0.5 0.5 0.5], 'GridAlpha', 0.3);
    
    %% GRAPH 5: ACCURACY PANEL WITH SCROLLBAR!
    errorFig.ax5 = subplot(3,2,6);
    axis(errorFig.ax5, 'off');
    set(errorFig.ax5, 'Color', [0.2 0.2 0.2]);
    
    % Create scrollable panel
    panelPos = get(errorFig.ax5, 'Position');
    
    % Create uipanel with scrollbar
    errorFig.scrollPanel = uipanel('Parent', errorFig.fig, ...
                                   'Units', 'normalized', ...
                                   'Position', panelPos, ...
                                   'BackgroundColor', [0.2 0.2 0.2], ...
                                   'BorderType', 'none');
    
    % Create scrollbar
    errorFig.scrollBar = uicontrol('Parent', errorFig.fig, ...
                                   'Style', 'slider', ...
                                   'Units', 'normalized', ...
                                   'Position', [panelPos(1)+panelPos(3)-0.02, panelPos(2), 0.02, panelPos(4)], ...
                                   'BackgroundColor', [0.3 0.3 0.3], ...
                                   'Min', 0, 'Max', 1, 'Value', 1, ...
                                   'Callback', @(src,evt) scrollText(errorFig));
    
    % Create text object for status (scrollable)
    errorFig.statusText = uicontrol('Parent', errorFig.scrollPanel, ...
                                    'Style', 'text', ...
                                    'Units', 'normalized', ...
                                    'Position', [0.02 0 0.96 2], ... % Height = 2 for scrolling
                                    'String', 'INITIALIZING...', ...
                                    'FontSize', 8, ...
                                    'FontName', 'FixedWidth', ...
                                    'BackgroundColor', [0.2 0.2 0.2], ...
                                    'ForegroundColor', 'white', ...
                                    'HorizontalAlignment', 'left', ...
                                    'VerticalAlignment', 'top');
    
    % Initialize data storage IN FIGURE USERDATA (persistent!)
    dataStruct = struct();
    dataStruct.time = [];
    dataStruct.trueAlt = [];
    dataStruct.noisyAlt = [];
    dataStruct.correctedAlt = [];
    dataStruct.trueYaw = [];
    dataStruct.noisyYaw = [];
    dataStruct.correctedYaw = [];
    dataStruct.trueSpeed = [];
    dataStruct.noisySpeed = [];
    dataStruct.correctedSpeed = [];
    dataStruct.driftAccum = 0;
    dataStruct.accelError = 0;
    dataStruct.lastPos = [];
    
    % CRITICAL: Store in figure's UserData (survives function calls!)
    set(errorFig.fig, 'UserData', dataStruct);
    
    errorFig.data = dataStruct; % Also keep reference
    
    fprintf('   ✓ Real-time error display created with scrollbar\n');
end

%% Scroll Callback
function scrollText(errorFig)
    if ~isfield(errorFig, 'statusText') || ~ishandle(errorFig.statusText)
        return;
    end
    
    scrollVal = get(errorFig.scrollBar, 'Value');
    textPos = get(errorFig.statusText, 'Position');
    
    % Move text up/down based on scroll
    % Value 1 = top, Value 0 = bottom
    newY = (scrollVal - 0.5) * (textPos(4) - 1);
    textPos(2) = newY;
    set(errorFig.statusText, 'Position', textPos);
end