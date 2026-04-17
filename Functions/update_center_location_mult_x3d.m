function update_center_location_mult_x3d(params)

    txrxfile='Boston.Channel generation SatCom.xml';
    txrxfileID=fopen(txrxfile,'r');txrxtext = fileread(txrxfile);fclose(txrxfileID);
    orig_str=extractBetween(txrxtext,'<TxRxSet>','</TxRxSet>','Boundaries','inclusive');
    new_str=orig_str;
    accuracy=16;
    format=strcat('%.',num2str(accuracy),'f');
    for ii=1:length(orig_str)
        if(contains(orig_str{ii},params.name))
            X_value=extractBetween(extractBetween(orig_str{ii},'<X>','</X>'),'"','"');
            Y_value=extractBetween(extractBetween(orig_str{ii},'<Y>','</Y>'),'"','"');
            Z_value=extractBetween(extractBetween(orig_str{ii},'<Z>','</Z>'),'"','"');
            %
            X_string=extractBetween(orig_str{ii},'<X>','</X>','Boundaries','inclusive');
            Y_string=extractBetween(orig_str{ii},'<Y>','</Y>','Boundaries','inclusive');
            Z_string=extractBetween(orig_str{ii},'<Z>','</Z>','Boundaries','inclusive');
            %
            ID_string=extractBetween(orig_str{ii},'<OutputID>','</OutputID>','Boundaries','inclusive');
            ID_val=extractBetween(extractBetween(orig_str{ii},'<OutputID>','</OutputID>'),'"','"');
            %
            Name_string=extractBetween(orig_str{ii},'<ShortDescription>','</ShortDescription>','Boundaries','inclusive');
            Name_value=extractBetween(extractBetween(orig_str{ii},'<ShortDescription>','</ShortDescription>'),'"','"');
            %
            loc = params.loc;
            new_X_value=cellstr(num2str(loc(1),format));
            new_Y_value=cellstr(num2str(loc(2),format));
            new_Z_value=cellstr(num2str(loc(3),format));
            %
            new_X_string=strrep(X_string,X_value,new_X_value);
            new_Y_string=strrep(Y_string,Y_value,new_Y_value);
            new_Z_string=strrep(Z_string,Z_value,new_Z_value);
            %
            new_ID_val=cellstr(num2str(str2num(ID_val{1}),'%d'));
            new_ID_string=strrep(ID_string,ID_val,new_ID_val);
            %
            new_Name_value=Name_value;
            new_Name_string=strrep(Name_string,Name_value,new_Name_value);
            %
            new_str{ii}=cell2mat(strrep(orig_str{ii},X_string,new_X_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},Y_string,new_Y_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},Z_string,new_Z_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},Name_string,new_Name_string));
            new_str{ii}=cell2mat(strrep(new_str{ii},ID_string,new_ID_string));
                %
            txrxtext=strrep(txrxtext,orig_str{ii},new_str{ii});
        end
    end
    txrxfileID=fopen(txrxfile,'w');fprintf(txrxfileID,'%s',txrxtext);fclose(txrxfileID);
end