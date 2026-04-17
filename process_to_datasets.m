clc;
clear all;
close all;


%% The AoA in the ray tracing simulation do not exactly match the direction of signal coming from satellite. Fix that manually, by calculating the correct direction using satellite's apparent position

PATH_ORDERS = {};
addpath("Functions\");

% Carrier frequency
f_c = 11.45e9;

% Speed of light
c = 299792458;

% User and satellites' trajectories
user = load('*LOCATIONS*');
user = user.user_traj;

Loss_atm = Add_atmospheric_attenuation(f_c);


%% get all the path information from Wireless Insite outputs (absolute angles)
% Downlink
folderID = 1;
while folderID <= 681
    folderID
    cd(strcat('Wireless_Insite_folders\LEO_SatCom_channel', num2str((folderID-1)*10+1)));
    cd('Channel generation SatCom')
    files = dir(strcat('*paths*.p2m'));
    path_order_temp = {};
    for i = 1:length(files)
        i
        file = dir(strcat('*paths*', num2str(23), '*.p2m'));
        % file = files(i);
        filename = 'Boston.paths.t001_51.r052.p2m';
        disp(filename);

        % r_sat = reshape(gpssat.app_position((folderID-1)*25+1, i, :), 1, 3);
        % v_sat = reshape(gpssat.velocity((folderID-1)*25+1, i, :), 1, 3);

        r_sat = [0,0,20];
        v_sat = [0,0,0];

        r_user = user.position((folderID-1)*10+1, :);
        v_user = user.velocity((folderID-1)*10+1, :);

        fidin=fopen(filename);
        paths=struct('summary',[],'num_inters',[], 'inter_locs', [], 'Pathgain',[], 'PHASE', [], 'ToA', [], 'Doppler', [], 'AOA_PHI',[],'AOA_THETA',[],'AOD_PHI',[],'AOD_THETA',[]);

        skipped_line = 0;
        locs = [];
        while ~ feof(fidin)
            tline=fgetl(fidin);
            if double(tline(1))>=48 && double(tline(1))<=57    % the line is for numbers
                tline = str2num(tline);
                if length(tline) > 3 % not the rows for the locations
                    paths.num_inters{end+1} = tline(2);
                    velocity = zeros(paths.num_inters{end}+2, 3);
                    velocity(1, :) = v_sat;
                    velocity(end, :) = v_user;
                    % Transmit power is 30 dBm (change if the transmit power is different)
                    dir_vec = (r_sat - r_user)/norm(r_sat - r_user);
                    theta = acos(dir_vec(3));
                    paths.Pathgain{end+1} = tline(3) - 30 - 1/cos(theta)*Loss_atm;
                    paths.PHASE{end+1} = tline(4);
                    paths.ToA{end+1} = tline(5);
                    paths.AOA_THETA{end+1} = tline(6); % elevation angle
                    paths.AOA_PHI{end+1} = tline(7); % azimuth angle
                    paths.AOD_THETA{end+1} = tline(8);
                    paths.AOD_PHI{end+1} = tline(9);
                end
            elseif tline(1) == 'T'
                paths.summary{end+1} = tline;
                tline=fgetl(fidin);
                locs = r_sat;
                doppler_temp = 0;

                for idx = 1:paths.num_inters{end}+1
                    tline = fgetl(fidin);
                    tline = str2num(tline);
                    locs = [locs; tline];
                    if norm(locs(idx+1, :) - locs(idx, :)) ~= 0
                        doppler_temp = doppler_temp + (velocity(idx, :) - velocity(idx+1, :))*(locs(idx+1, :) - locs(idx, :))'*1/norm(locs(idx+1, :) - locs(idx, :))*f_c/c;
                    end
                end
                paths.inter_locs{end+1} = locs;
                paths.Doppler{end+1} = doppler_temp;
                locs = [];
            end
        end
        if isempty(paths.ToA) ~= 1
            [min_toa, idx_min] = min(cell2mat(paths.ToA));
            ToA_offset = 0;
            min_locs = paths.inter_locs{idx_min};

            for idx0 = 1:paths.num_inters{idx_min}+1
                ToA_offset = ToA_offset + norm(min_locs(idx0, :) - min_locs(idx0+1, :))/c;
            end

            paths.ToA = num2cell(cell2mat(paths.ToA) - min_toa + ToA_offset);

            if sum(cell2mat(paths.num_inters) == 0) == 1
                disp("LoS path available \n");
                [~, los_idx] = min(cell2mat(paths.num_inters));

                dirs = (r_sat - r_user)/norm(r_sat - r_user);
                theta = 180/pi*acos(dirs(3));
                phi = 180/pi*angle(dirs(1) + 1i*dirs(2));

                paths.AOA_THETA = num2cell(cell2mat(paths.AOA_THETA) + theta - paths.AOA_THETA{los_idx});
                paths.AOA_PHI = num2cell(cell2mat(paths.AOA_PHI) + phi - paths.AOA_PHI{los_idx});
                paths.Distance = norm(r_sat - r_user);
            end
        end
        % path_order_temp{end+1} = paths;
        % fclose(fidin);
        fclose(fidin);

        % Only store paths with at least one Pathgain entry
        % paths.Pathgain
        if ~isempty(paths.Pathgain) && length(paths.Pathgain) >= 1
            path_order_temp{end+1} = paths;
        end
    end
    cd ..

    folderID = folderID + 1;
    PATH_ORDERS{end+1} = path_order_temp;
    cd ..
    cd ..

end


%% Save the database

DS_dir = 'UE_Data/';
stored = strcat(DS_dir, 'UE.mat');
nonEmptyPATHS = PATH_ORDERS(~cellfun(@isempty, PATH_ORDERS));
save(stored, 'nonEmptyPATHS')