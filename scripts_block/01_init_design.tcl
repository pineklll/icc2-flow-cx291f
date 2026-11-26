source -echo -verbose common_setting.tcl 

###variables
set current_step "init_design"
set nlib_dir "../nlib"

###create nlib
file delete -force $nlib_dir/${design}.nlib
create_lib -technology $synopsys_tech_tf -ref_libs $ndm_files $nlib_dir/${design}.nlib

set_host_options -max_cores 8

###read verilog
read_verilog -library ${design}.nlib -design $design -top $design ${import_netlists}
current_design
link_block -f

##initialization settings for icc2
source -echo -verbose initialization_setting.tcl

create_net -power VDD
create_net -ground VSS

###connect pg
connect_pg_net -net VDD [get_pins -physical_context *VCCK] -verbose
connect_pg_net -net VSS [get_pins -physical_context *GNDK] -verbose


###fp
#initialize_floorplan -control_type die -boundary {{0 0}  {125.84 95}} -core_offset  {3.64 3.6 3.64 3.6}
#move sram manually

set inport [remove_from_collection [get_ports *] [get_ports * -filter "direction==out"]]
set outport  [remove_from_collection [get_ports *] [get_ports * -filter "direction==in"]]
set_individual_pin_constraints -ports $inport -allowed_layers M5 -sides 1 -pin_spacing 5
set_individual_pin_constraints -ports $outport -allowed_layers M5 -sides 3 -pin_spacing 5
place_pins -self

write_def -cell_types macro -include {cells ports specialnets} fp.def
#read_def ./fp.def

create_keepout_margin -outer {2 0 2 5}  [get_flat_cells * -filter is_hard_macro==true]
create_placement_blockage -type hard -name pb_1 -boundary {{3.6400 3.6000} {122.2000 64.2000}}

create_tap_cells -lib_cell $tapcell_ref -pattern stagger -distance 50 -skip_fixed_cells

connect_pg_net -net VDD [get_pins -physical_context *VCCK] -verbose
connect_pg_net -net VSS [get_pins -physical_context *GNDK] -verbose
connect_pg_net -net VDD [get_pins -physical_context *VDD] -verbose
connect_pg_net -net VSS [get_pins -physical_context *VSS] -verbose
connect_pg_net -all_blocks -automatic

###power plan
source pns.tcl

### save design
save_block -as ${design}_${current_step}
save_lib -all
exit
