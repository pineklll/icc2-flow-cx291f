source -echo -verbose common_setting.tcl

###variables
set current_step "place_opt"
set previous_step "init_design"
set nlib_dir "../nlib"

###open database
open_lib ${nlib_dir}/${design}.nlib
copy_block -from_block ${design}_${previous_step} -to_block ${design}_${current_step} -force
open_block ${design}_${current_step}

source -echo -verbose initialization_setting.tcl
set_host_options -max_cores 8

###mmmc
source scenarios_setup.tcl
current_scenario func_ss1p08v125c_rcworst
report_pvt

### opt cell selection
set_attribute [get_lib_cells $dontuse_ref] dont_use true

set_dont_touch [get_lib_cells */TIE0X4CR9] false
set_dont_touch [get_lib_cells */TIE1X4CR9] false
set_attribute [get_lib_cells */TIE0X4CR9] dont_use false
set_attribute [get_lib_cells */TIE1X4CR9] dont_use false
set_lib_cell_purpose -include {optimization} [get_lib_cells */TIE0X4CR9]
set_lib_cell_purpose -include {optimization} [get_lib_cells */TIE1X4CR9]

###set routing layer
set_ignored_layers -min_routing_layer M2 -max_routing_layer M5

###app options
set_app_option -name place.coarse.continue_on_missing_scandef -value "true"
set_app_option -name opt.common.user_instance_name_prefix -value "POPT_"
set_app_option -name place_opt.final_place.effort -value "medium"
set_app_option -name place_opt.flow.enable_ccd -value "false"
set_app_option -name place_opt.flow.trial_clock_tree -value "false"
set_app_option -name opt.area.effort -value "high"
set_app_option -name opt.timing.effort -value "high"
set_app_option -name opt.tie_cell.max_fanout -value 8


###rcscaling factor
set_extraction_options \
-corners ss1p08v125c_rcworst \
-late_vr_horizontal_cap_scale 1.05 \
-early_vr_horizontal_cap_scale 1.05 \
-late_vr_vertical_cap_scale 1.05 \
-early_vr_vertical_cap_scale 1.05 \
-late_vr_horizontal_res_scale 1.05 \
-early_vr_horizontal_res_scale 1.05 \
-late_vr_vertical_res_scale 1.05 \
-early_vr_vertical_res_scale 1.05

set clock_nets [get_net -of [all_fanout -flat -clock_tree] -top_net_of_hierarchical_group]
set_ideal_network -no_propagate $clock_nets

###path group
set mem [get_flat_cells -filter "is_memory_cell==true"]
group_path -name in2reg -from [all_inputs] -to [all_registers]
group_path -name reg2out -from [all_registers] -to [all_outputs]
group_path -name in2out -from [all_inputs] -to [all_outputs]
group_path -name reg2reg -from [all_registers] -to [all_registers]
group_path -name reg2mem -from [all_registers] -to $mem
group_path -name mem2reg -from $mem -to [all_registers]

remove_clock_uncertainty [all_clocks]
set_clock_uncertainty -setup 0.45 [all_clocks]
set_clock_uncertainty -hold  0.05 [all_clocks]

###run placement
place_opt -from initial_place -to final_opto

###connect pg
connect_pg_net -all_blocks -automatic

set reports_dir "../reports/${current_step}"
file mkdir $reports_dir

##check legality 
check_legality -verbose > ${reports_dir}/check_legality.rpt
##check timing
report_qor -summary -significant_digits 4 > ${reports_dir}/report_qor.summary.rpt
report_timing -nosplit -transition_time -capacitance -derate -delay_type max -significant_digits 4 -nworst 1 -physical -max_paths 100 > ${reports_dir}/report_timing.data.rpt
##create_utilization_configuration
report_utilization

save_block -as ${design}_${current_step}
save_lib -all

exit
