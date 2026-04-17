function update_plane_wave_params_mult_x3d(params)

    txrxfile='Boston.Channel generation SatCom.xml';
    txrxfileID=fopen(txrxfile,'r');txrxtext = fileread(txrxfile);fclose(txrxfileID);
    orig_str=extractBetween(txrxtext,'<TxRxSet>','</TxRxSet>','Boundaries','inclusive');
    new_str=orig_str;
    accuracy=16;
    format=strcat('%.',num2str(accuracy),'f');
    for ii=1:length(orig_str)
        if(contains(orig_str{ii},params.name))
            phi_value = extractBetween(extractBetween(orig_str{ii},'<PhiConstantIncidenceAngle>','</PhiConstantIncidenceAngle>'),'"','"');
            theta_value = extractBetween(extractBetween(orig_str{ii},'<ThetaConstantIncidenceAngle>','</ThetaConstantIncidenceAngle>'),'"','"');
            pow_den_value = extractBetween(extractBetween(orig_str{ii},'<PowerDensity>','</PowerDensity>'),'"','"');
            %
            phi_string = extractBetween(orig_str{ii},'<PhiConstantIncidenceAngle>','</PhiConstantIncidenceAngle>','Boundaries','inclusive');
            theta_string = extractBetween(orig_str{ii},'<ThetaConstantIncidenceAngle>','</ThetaConstantIncidenceAngle>','Boundaries','inclusive');
            pow_den_string = extractBetween(orig_str{ii},'<PowerDensity>','</PowerDensity>','Boundaries','inclusive');
            %
            ID_string = extractBetween(orig_str{ii},'<OutputID>','</OutputID>','Boundaries','inclusive');
            ID_val = extractBetween(extractBetween(orig_str{ii},'<OutputID>','</OutputID>'),'"','"');
            %
            Name_string = extractBetween(orig_str{ii},'<ShortDescription>','</ShortDescription>','Boundaries','inclusive');
            Name_value = extractBetween(extractBetween(orig_str{ii},'<ShortDescription>','</ShortDescription>'),'"','"');
            %
            phi = params.phi;
            theta = params.theta;
            pow_den = params.pow_den;
            new_phi_value = cellstr(num2str(phi,format));
            new_theta_value = cellstr(num2str(theta,format));
            exponent = floor(0.1*pow_den);
            mantissa = 10^(0.1*pow_den - exponent);
            new_pow_den_value = cellstr(strcat(num2str(mantissa,format), 'e', num2str(exponent)));
            %
            new_phi_string=strrep(phi_string,phi_value,new_phi_value);
            new_theta_string=strrep(theta_string,theta_value,new_theta_value);
            new_pow_den_string=strrep(pow_den_string,pow_den_value,new_pow_den_value);
            %
            new_ID_val=cellstr(num2str(str2num(ID_val{1}),'%d'));
            new_ID_string=strrep(ID_string,ID_val,new_ID_val);
            %
            new_Name_value=Name_value;
            new_Name_string=strrep(Name_string,Name_value,new_Name_value);
            %
            new_str{ii}=cell2mat(strrep(orig_str{ii},phi_string,new_phi_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},theta_string,new_theta_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},pow_den_string,new_pow_den_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},Name_string,new_Name_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},ID_string,new_ID_string));
                %
            txrxtext=strrep(txrxtext,orig_str{ii},new_str{ii});
        end
    end
    txrxfileID=fopen(txrxfile,'w');fprintf(txrxfileID,'%s',txrxtext);fclose(txrxfileID);
end