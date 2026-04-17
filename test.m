paths = PATH_ORDERS;

N = 8;

delay_spread = zeros(1, N);
phi = zeros(N, 25);
pathgain = zeros(N, 25);

for i = 1:N
    toa = cell2mat(paths{1}{i}.ToA);
    L = length(toa);
    pathgain_temp = cell2mat(paths{1}{i}.Pathgain);
    pathgain(i, 1:L) = 10*log10(10.^(0.1*pathgain_temp)/sum(10.^(0.1*pathgain_temp)));
    theta = cell2mat(paths{1}{i}.AOA_THETA);
    phi(i, 1:L) = cell2mat(paths{1}{i}.AOA_PHI);

    mean_delay_spread = sum(10.^(0.1*pathgain(i, 1:L)).*toa)/sum(10.^(0.1*pathgain(i, 1:L)));
    delay_spread(i) = sqrt(sum(10.^(0.1*pathgain(i, 1:L)).*((toa - mean_delay_spread).^2))/sum(10.^(0.1*pathgain(i, 1:L))));
    
    % figure(2*i-1);
    % stem(phi(i, 1:L), pathgain(i, 1:L), 'BaseValue', -60);
    % ylabel("Normalized pathgain (dB)");
    % xlabel("Azimuth (degrees)");
    % xlim([-200, 200]);
    % hold on;
    figure(2*i);
    stem(toa-min(toa), pathgain(i, 1:L), 'BaseValue', -60);
    ylabel("Normalized pathgain (dB)");
    xlabel("Delay (seconds)");
end

% figure(4);
% stem(phi, pathgain, 'BaseValue', -60);
% ylabel("Normalized pathgain (dB)");
% xlabel("Azimuth (degrees)");


% toa = Paths(1).tau;
% pathgain = 10*log10(Paths(1).gain);
% 
% figure(1);
% stem(toa(2:end), pathgain(2:end), 'BaseValue', -240);
% ylabel("Pathgain (dB)");
% xlabel("Delay (seconds)");

% figure(2);
% stem(phi, pathgain, 'BaseValue', -60);
% ylabel("Normalized pathgain (dB)");
% xlabel("Azimuth (degrees)");
