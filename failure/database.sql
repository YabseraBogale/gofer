create table if not exists pc_data(
	
	pc_id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
	pc_type varchar(15) not null,
	pc_installation_date date not null,
	pc_harddisk_size float not null,
	pc_ram_size float not null,
	pc_harddisk_type varchar(20) not null,
	pc_ram_type varchar(20) not null,
	pc_manfacture text not null
	
);


CREATE TABLE if not exists  pc_failure(

	failure_id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    pc_id uuid NOT NULL REFERENCES pc_data(pc_id) ON DELETE CASCADE,
	component varchar(30) NOT NULL,
	failed_at timestamptz NOT NULL
	
);

