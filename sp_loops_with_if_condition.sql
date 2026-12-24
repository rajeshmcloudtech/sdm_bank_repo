create or replace procedure sp_loops_with_if_condition()
returns varchar2(10000)
language sql
as 
declare
v_input  number(10);
begin
create or replace temporary table temp_tmp (no number(10),status varchar(100),load_date timestamp);
 
for v_input in 1 to 12 do 
			if (mod(v_input,2) = 0) then
            insert into temp_tmp values (:v_input,'even number',current_timestamp());
			else  
				insert into temp_tmp values (:v_input,'odd number',current_timestamp());
			end if;	
end for;
return 'Iteration completed ';
end;
