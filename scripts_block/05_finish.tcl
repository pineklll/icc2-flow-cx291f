### load setting
source -echo -verbose common_setting.tcl

### variables
set current_step    "chipfinish"
set previous_step   "route_opt"
set nlib_dir        "../nlib"

### open database
open_lib ${nlib_dir}/${design}.nlib
copy_block -from_block ${design}_${previous_step} -to_block ${design}_${current_step} -force
open_block ${design}_${current_step}

### initialize setting
set scenario_list $routeopt_scenarios
source -echo -verbose initialization_setting.tcl
source -echo -verbose scenarios_setup.tcl

foreach scenario [get_attr [all_scenarios] name] {
        echo "Information: Setting propagated clock on scenario $scenario"
        current_scenario $scenario
        set_propagated_clock [get_clocks -filter "is_virtual==false"]
        set_clock_uncertainty -setup 0.15 [all_clocks]
        set_clock_uncertainty -hold 0.04 [all_clocks]
}

### routing layer
set_ignored_layers -min_routing_layer M1 -max_routing_layer M5

### insert decap/filler
set_attribute $decapcell_ref  dont_touch false
set_attribute $decapcell_ref  dont_use false
set_dont_touch [get_lib_cells $decapcell_ref] false
create_stdcell_fillers -lib_cells $decapcell_ref -continue_on_error
remove_stdcell_fillers_with_violation
route_eco
create_stdcell_fillers -lib_cells $fillers_ref -continue_on_error

### connect pg
connect_pg_net -all_blocks -automatic

### text
set net_name VDD
set power_shapes [get_shapes -filter "@owner.name == $net_name && @layer_name == M6"]
foreach_in_coll shape $power_shapes {
    set bbox [get_attr $shape bbox]
    set llx [lindex $bbox 0 0]
    set lly [lindex $bbox 0 1]
    set urx [lindex $bbox 1 0]
    set ury [lindex $bbox 1 1]
    set x_coord [expr ($llx + [expr ($urx - $llx)/2.0]) ]
    set y_coord [expr ($lly + [expr ($ury - $lly)/2.0]) ]

    create_shape -shape_type text -layer M6 -origin [list $x_coord $y_coord] -height 1 -orientation R0 -justification LB -text "VDD"
    create_shape -shape_type text -layer TEXT_M6 -origin [list $x_coord $y_coord] -height 1 -orientation R0 -justification LB -text "VDD"
}

set net_name VSS
set power_shapes [get_shapes -filter "@owner.name == $net_name && @layer_name == M6"]
foreach_in_coll shape $power_shapes {
    set bbox [get_attr $shape bbox]
    set llx [lindex $bbox 0 0]
    set lly [lindex $bbox 0 1]
    set urx [lindex $bbox 1 0]
    set ury [lindex $bbox 1 1]
    set x_coord [expr ($llx + [expr ($urx - $llx)/2.0]) ]
    set y_coord [expr ($lly + [expr ($ury - $lly)/2.0]) ]

    create_shape -shape_type text -layer M6 -origin [list $x_coord $y_coord] -height 1 -orientation R0 -justification LB -text "VSS"
    create_shape -shape_type text -layer TEXT_M6 -origin [list $x_coord $y_coord] -height 1 -orientation R0 -justification LB -text "VSS"
}

### save
save_block -as ${design}_${current_step}
save_lib -all

file mkdir ../data

### write data
# gds/oasis
set gds_file "../data/${design}_${current_step}.gds.gz"
set cell_gds [list \
/mnt/nfs_share/EE291F/library/gds/M31GPSC900HL055PR.gds \
/mnt/nfs_share/EE291F/library/gds/M31GPSC900HL055PL.gds \
/mnt/nfs_share/EE291F/library/gds/mem55lpw128d16sp.gds \
]
set layer_map_file "/mnt/sharefile/EE291F/tech/icc2gds.map"

if {[get_routing_blockages * -quiet] != "" } {
    remove_routing_blockages *
}

set_app_options -name file.gds.contact_prefix -value "${design}_"
write_gds -design ${design}_${current_step} -lib_cell_view frame -hierarchy all -output_pin all -layer_map_format icc_default -keep_data_type -long_names -units 1000 -layer_map $layer_map_file -merge_files ${cell_gds} $gds_file

# netlist
change_names -rules verilog -hierarchy
set netlist_name "../data/${design}_${current_step}.v.gz"
write_verilog -compress gzip $netlist_name -exclude {all_physical_cells analog_pg corner_cells cover_cells diode_cells empty_modules end_cap_cells physical_only_cells filler_cells pg_objects well_tap_cells leaf_module_declarations}

# lvs netlist
set lvs_netlist "../data/${design}_${current_step}.lvs.v.gz"
set physical_only_cells [get_lib_cells {*/TAP* */FILLER32* */FILLER16* */FILLER8* */FILLER4* */FILLER3* */FILLER2* */FILLER1*}]
write_verilog -compress gzip $lvs_netlist -exclude {scalar_wire_declarations leaf_module_declarations empty_modules} -force_no_reference $physical_only_cells -hierarchy all


### exit
exit

