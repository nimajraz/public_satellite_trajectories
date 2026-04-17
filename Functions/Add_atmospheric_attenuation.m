function Loss_atm = Add_atmospheric_attenuation(f_c)
    
    [~, ~, T, P, ~, ~, sigma] = atmos(0:100e3);
    T = T - 273.15; % Convert the temperature into degree Celsius from Kelvin
    Loss_atm = sum(arrayfun(@(t, p, r)gaspl(1, f_c, t, p, r), T, P, 7.5*sigma));
end