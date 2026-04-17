Path = 'Satellite_Trajectories\TLE_files\Starlink_LEO_Satellite_Trajectory.mat';
star_leo_sat = load(Path);
leo_sat_traj = star_leo_sat.leo_sat_traj;

phi = zeros(37500, 50);
theta = zeros(37500, 50);
dir = zeros(50, 3);

for i = 1:37500
    for i_sat = 1:50
        r_sat = reshape(leo_sat_traj.position(i, i_sat, :), 3, 1);
        if norm(r_sat) == 0
            continue;
        end
        dir_temp = r_sat/norm(r_sat);
        theta_temp = acos(dir_temp(3))*180/pi;
        if dir_temp(1) >= 0
            phi_temp = asin(dir_temp(2)/sin(theta_temp*pi/180))*180/pi;

        elseif dir_temp(2) >= 0
            phi_temp = acos(dir_temp(1)/sin(theta_temp*pi/180))*180/pi;

        else
            phi_temp = -acos(dir_temp(1)/sin(theta_temp*pi/180))*180/pi;
        end
        phi(i, i_sat) = mod(phi_temp, 360);
        theta(i, i_sat) = theta_temp;

        if i == 37500
            dir(i_sat, :) = dir_temp;
        end
    end
end

scatter3(dir(:, 1), dir(:, 2), dir(:, 3));
hold on;
quiver3(0,0,0,0,0,1,'b','LineWidth',1);
quiver3(0,0,0,0,1,0,'b','LineWidth',1);
quiver3(0,0,0,1,0,0,'b','LineWidth',1);
quiver3(0,0,0,0,0,-1,'b','LineWidth',1);
quiver3(0,0,0,0,-1,0,'b','LineWidth',1);
quiver3(0,0,0,-1,0,0,'b','LineWidth',1);
xlabel("x-axis");
ylabel("y-axis");
zlabel("z-axis");
hold off;