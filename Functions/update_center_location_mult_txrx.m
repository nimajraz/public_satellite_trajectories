function update_center_location_mult_txrx(params)

    txrxfile='Boston.txrx';
    txrxfileID=fopen(txrxfile,'r');txrxtext = fileread(txrxfile);txrxcell = textscan(txrxfileID,'%s');fclose(txrxfileID);
    %
    ii=1;
    while(ii<=length(txrxcell{:}))
        
        if(strcmp(txrxcell{1}(ii),'begin_<points>') && contains(txrxcell{1}(ii+1),params.name))
            begin_ii=ii;
            while(~strcmp(txrxcell{1}(ii),'end_<points>'))
                ii=ii+1;
            end
            end_ii=ii;
            
            cells_to_copy=txrxcell{1}(begin_ii:end_ii);
            
            start_str = strcat(cells_to_copy{1}," ",cells_to_copy{2});
            start_ind = strfind(txrxtext,start_str);
            end_str = strcat(cells_to_copy{end});
            end_ind = strfind(txrxtext(start_ind:end),end_str);
            end_ind = end_ind(1) + start_ind + length(end_str);
            
            string_to_copy=txrxtext(start_ind:end_ind);
            
            jj=1;
            while(~strcmp(cells_to_copy(jj),'nVertices'))
                    jj=jj+1;
            end
            nVertices=str2double(cells_to_copy(jj+1));
            total_points=nVertices*3;
            %
            points_in_cell=cells_to_copy(jj+2:total_points+jj+1);
            accuracy=length(points_in_cell{1})-2;
            format=strcat('%.',num2str(accuracy),'f');
            orig_str=join(join(reshape(points_in_cell,[3,nVertices])'),[char(13) newline]);
            % This is to avoid the problem we are having with the negative
            % sign
            orig_str_mat=cell2mat(orig_str);
            orig_str_mat=[newline orig_str_mat];
            %
            new_string = [];
            
            loc=params.loc;
    
            points=str2double(cells_to_copy(jj+2:total_points+jj+1));
            points(1) = loc(1);
            points(2) = loc(2);
            points(3) = loc(3);
            new_points=cellstr(num2str(points,format));
            new_str=join(join(reshape(new_points,[3,nVertices])'),[char(13) newline]);
    
            lines_to_copy=splitlines(string_to_copy);
            name_line=lines_to_copy{1};
            new_name_line=name_line;
    
            id_line=lines_to_copy{2};
            id_line_split=strsplit(id_line);
            id_val=str2num(id_line_split{end});
            new_id_val=id_val;
            new_id_line=strcat(id_line_split(1)," ",num2str(new_id_val));
    
            new_str_mat=cell2mat(new_str);
            new_str_mat=[newline new_str_mat];
            edited_string_to_copy = strrep(string_to_copy,orig_str_mat,new_str_mat);
            edited_string_to_copy = strrep(edited_string_to_copy,name_line,new_name_line);
            edited_string_to_copy = strrep(edited_string_to_copy,id_line,new_id_line);
            new_string = [new_string char(edited_string_to_copy)];
            
            txrxtext = strrep(txrxtext,string_to_copy,new_string);
            
            ii=ii+1;
            
        else
            ii=ii+1;
        end
    txrxfileID=fopen(txrxfile,'w');fprintf(txrxfileID,'%s',txrxtext);fclose(txrxfileID);
end