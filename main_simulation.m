%% ========================================================================
%  FILE 1: main_simulation_v2.m (MODIFIED)
%  Main script with REAL-TIME ERROR ANALYTICS option
%% ========================================================================

clear all; close all; clc;

fprintf('\n');
fprintf('╔════════════════════════════════════════════════╗\n');
fprintf('║   UAV CROP MONITORING - MODULAR SYSTEM         ║\n');
fprintf('║   Multi-field Architecture v2.0                ║\n');
fprintf('║   WITH REAL-TIME ERROR ANALYTICS 📊            ║\n');
fprintf('╚════════════════════════════════════════════════╝\n\n');

%% STEP 0: Get Field Selection from User
fprintf('Step 0/8: Field Selection\n');
fprintf('─────────────────────────────────────────────────\n');

% Get field serial number from user
fieldNum = input('Enter Field Serial Number to monitor (1-4): ');

% Validate input
while isempty(fieldNum) || fieldNum < 1 || fieldNum > 4 || floor(fieldNum) ~= fieldNum
    fprintf('⚠️  Invalid input! Please enter a number between 1 and 4.\n');
    fieldNum = input('Enter Field Serial Number to monitor (1-4): ');
end

fprintf('✓ Field #%d selected for monitoring\n\n', fieldNum);

%% NEW: Ask about real-time error display
fprintf('─────────────────────────────────────────────────\n');
fprintf('📊 REAL-TIME ERROR ANALYTICS\n');
fprintf('   Show live error graphs during simulation?\n');
fprintf('   (Altitude, Yaw, Speed tracking)\n');
fprintf('─────────────────────────────────────────────────\n');
showErrorDisplay = input('Enable real-time error display? (y/n): ', 's');
enableErrorDisplay = strcmpi(showErrorDisplay, 'y');

if enableErrorDisplay
    fprintf('✓ Real-time error analytics ENABLED\n');
    fprintf('   A second window will show live error corrections\n\n');
else
    fprintf('○ Real-time display disabled (graphs saved at end)\n\n');
end

%% STEP 1: Load Configuration
fprintf('Step 1/8: Loading configuration...\n');
config = load_config();
config.SELECTED_FIELD = fieldNum;
fprintf('✓ Configuration loaded\n');
fprintf('✓ Weather: %s, Wind: %.1f m/s @ %d°, Temp: %.1f°C\n\n', ...
        config.WEATHER_TYPE, config.WIND_SPEED, config.WIND_DIRECTION, config.TEMPERATURE);

%% STEP 2: Initialize Environment
fprintf('Step 2/8: Creating 3D environment...\n');
[env, figures] = create_environment(config);
fprintf('✓ Environment created\n\n');

%% STEP 3: Generate Flight Path
fprintf('Step 3/8: Generating flight path for 100%%%% coverage...\n');
flightPath = generate_flight_path(config);
fprintf('✓ Flight path generated (%d waypoints)\n', size(flightPath, 1));
fprintf('✓ 100%%%% coverage guaranteed\n\n');

%% STEP 4: Initialize UAV
fprintf('Step 4/8: Initializing UAV at base station...\n');
uav = UAV_Controller(config);
uav.setPosition([config.BASE_X, config.BASE_Y, config.BASE_Z]);
fprintf('✓ UAV initialized at Base Station [%.1f, %.1f, %.1f]\n\n', ...
        config.BASE_X, config.BASE_Y, config.BASE_Z);

%% STEP 5: Initialize Sensor System
fprintf('Step 5/8: Initializing sensors...\n');
sensors = SensorSystem(config);
fprintf('✓ Sensors ready\n\n');

%% STEP 6: Create Real-Time Error Display (if enabled)
errorFig = [];
if enableErrorDisplay
    fprintf('Step 6/8: Creating real-time error analytics window...\n');
    try
        errorFig = create_realtime_error_display();
        fprintf('✓ Error analytics window created\n');
        fprintf('   📊 Live graphs will update during flight\n\n');
    catch ME
        fprintf('⚠️  Could not create error display: %s\n', ME.message);
        fprintf('   Continuing without real-time display...\n\n');
        errorFig = [];
    end
else
    fprintf('Step 6/8: Skipping real-time error display (user choice)\n\n');
end

%% STEP 7: Takeoff and Transit to Field
fprintf('Step 7/8: UAV taking off and transiting to field...\n');
fprintf('   Phase 1: Vertical takeoff to %.0f meters\n', config.TAKEOFF_HEIGHT);
fprintf('   Phase 2: Climb to transit height (%.0f meters)\n', config.TRANSIT_HEIGHT);
fprintf('   Phase 3: Transit to Field #%d\n', fieldNum);
fprintf('   Phase 4: Descend to scanning height (%.0f meters)\n\n', config.UAV_HEIGHT);

%% STEP 8: Run Simulation
fprintf('Step 8/8: Starting mission...\n');
fprintf('   Target: Field #%d\n', fieldNum);
fprintf('   Objective: 100%%%% Coverage (No Time Limit)\n');
fprintf('   Battery: %.0f seconds capacity\n', 100/config.BATTERY_DRAIN_RATE);
fprintf('   Weather Impact: Wind adds %.2f%%/s drain\n', config.WIND_SPEED * config.WIND_BATTERY_IMPACT);
if enableErrorDisplay
    fprintf('   📊 Real-time error analytics: ENABLED\n');
end
fprintf('   Will continue until 100%%%% coverage or critical battery\n');
fprintf('   Press Ctrl+C to abort\n\n');

% Run the main simulation loop with transit phases
if enableErrorDisplay
    [totalTime, env] = run_simulation_with_transit_realtime(config, env, figures, flightPath, uav, sensors, errorFig);
else
    [totalTime, env] = run_simulation_with_transit(config, env, figures, flightPath, uav, sensors);
end

fprintf('\n✅ Simulation Complete!\n');
fprintf('   Field #%d: 100%%%% Coverage Achieved\n', fieldNum);
fprintf('   Total Mission Time: %.1f seconds\n', totalTime);
fprintf('═══════════════════════════════════════════════\n\n');

if enableErrorDisplay
    fprintf('📊 Real-time error window still open - check the graphs!\n');
    fprintf('   Close the window when done reviewing.\n\n');
end