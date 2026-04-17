clear all;
close all;
clc;

p1 = [120.91, 6.65, -231.79, -134.14, -41.29, -235.47, -15.34, -88.48, -59.2, -262.25, -103.89, -156.21, -285.73, -27.53, 111.46, 57.65, 493.76, 142.79, 81.10, 260.01; ...
    -301.29, -196.78, -263.04, -139.71, -19.7, -267.11, -419.17, -307.99, -265.49, -432.35, -411.74, -539.73, -526.67, -330.22, -88.27, -29.96, 67.55, -97.19, -101.29, -310.27; ...
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

p2 = [8.72, -91.24, -139.40, -40.72, 57.6, -110.75, -139.48, 7.66, -144.34, -112.29, 45.77, -175.45, -266.47, 123.41, 16.26, -36.06, 372, 292.43, -33.59, 232.5; ...
    -198.91, -93.74, -143.15, -21.72, 93.13, -350.57, -334.05, -192.35, -389.14, -414.10, -426.62, -391.17, -376.81, -334.01, -204.36, -147.59, -20.6, -81.28, -4.36, -162.74; ...
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

n_segments = length(p1);

roadWidth = 8;
origin = [0 0 0];
speed = 10;

imu_sampling_rate = 125;

user_traj = repmat(struct('position', [], 'velocity', []), n_segments, 1);

for i_segment = 1:n_segments
    scenario = drivingScenario('GeoReference', origin, 'SampleTime', 1/imu_sampling_rate);
    car = vehicle(scenario,'ClassID',1,'Length',4,'Width',2,'Height',1.2, 'Name', 'Car');
    roadCenters = [p1(:, i_segment)';
                   p2(:, i_segment)'];

    road(scenario,roadCenters,roadWidth);

    idx = 1; 
    N_samples = 8000;
    true_position = zeros(N_samples, 3);
    true_velocity = zeros(N_samples, 3);
    true_acceleration = zeros(N_samples, 3);
    true_orientation = zeros(N_samples, 3);
    true_ang_velocity = zeros(N_samples, 3);

    waypoints = roadCenters;
    smoothTrajectory(car, waypoints, speed);
    plot(scenario, 'Waypoints','off');

    while advance(scenario)
        gTruth = state(car);
        true_position(idx, :) = gTruth.Position + [0, 0, 2]; % Height of vehicle
        true_velocity(idx, :) = gTruth.Velocity;
        true_acceleration(idx, :) = gTruth.Acceleration;
        true_orientation(idx, :) = gTruth.Orientation;
        true_ang_velocity(idx, :) = gTruth.AngularVelocity;
        idx = idx+1;
    end
    user_traj(i_segment).position = true_position(1:idx-1, :);
    user_traj(i_segment).velocity = true_velocity(1:idx-1, :);
    user_traj(i_segment).acceleration = true_acceleration(1:idx-1, :);
    user_traj(i_segment).orientation = true_orientation(1:idx-1, :);
    user_traj(i_segment).ang_velocity = true_ang_velocity(1:idx-1, :);
end

save('User_Trajectories\User_Trajectory_segments.mat', "user_traj");