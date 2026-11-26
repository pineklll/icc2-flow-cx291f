remove_scenarios -all
remove_corners -all
remove_modes -all

###create modes,corners and scenarios : check errors
##func_ss1p08v125c_rcworst
if {[get_scenario func_ss1p08v125c_rcworst -quiet] == ""} {
	if {[get_modes func -quiet] == ""} {
		create_mode func
	}
	if {[get_corner ss1p08v125c_rcworst -quiet] == ""} {
		create_corner ss1p08v125c_rcworst
	}
	
	create_scenario -mode func -corner ss1p08v125c_rcworst -name func_ss1p08v125c_rcworst
	current_scenario func_ss1p08v125c_rcworst


	read_parasitic_tech -layermap $itf_tluplus_map -tlup $icc2rc_tech(rcworst)
	set_parasitic_parameters -corners ss1p08v125c_rcworst -late_spec HLMC_cl055lp_1p7m_1tm4x_rcworst.tlup -early_spec HLMC_cl055lp_1p7m_1tm4x_rcworst.tlup

	remove_sdc -scenarios [current_scenario]
	source -echo -verbose $datadir/example1Sram.sdc

# set clock uncertainty
	if {[regexp {place_opt} $current_step]} {
		set_clock_uncertainty -setup 0.45 [all_clocks]
	} elseif {[regexp {clock_opt_cts} $current_step] } {
		set_clock_uncertainty -setup 0.3 [all_clocks]
		set_clock_uncertainty -hold 0.05 [all_clocks]
	} elseif {[regexp {clock_opt_opto} $current_step] } {
		set_clock_uncertainty -setup 0.28 [all_clocks]
		set_clock_uncertainty -hold 0.05 [all_clocks]
	} elseif {[regexp {route_opt} $current_step] } {
		set_clock_uncertainty -setup 0.15 [all_clocks]
		set_clock_uncertainty -hold 0.04 [all_clocks]
	}

	set_max_transition 0.08 [get_clock *] -clock_path
	set_max_transition 0.32 [get_clock *] -data_path

	set_operating_conditions -analysis_type on_chip_variation 
	set_timing_derate -late -clock 1.048
	set_timing_derate -late -data 1.081
	set_timing_derate -early -clock 0.952
	set_timing_derate -early -data 0.96

        set_voltage 1.08 -min 1.08 -object_list {VDD} -corner ss1p08v125c_rcworst
        set_voltage 0 -object_list {VSS}
        set_temperature 125 -corners ss1p08v125c_rcworst
        set_process_label ss1p08v125c

	if {[string match $current_step "place_opt"]} {
	set_scenario_status func_ss1p08v125c_rcworst -active true -setup true -hold false -max_capacitance true -max_transition true -min_capacitance true -leakage_power false -dynamic_power false
	} else {
	set_scenario_status func_ss1p08v125c_rcworst -active true -setup true -hold true -max_capacitance true -max_transition true -min_capacitance true -leakage_power false -dynamic_power false
	}

}

###func_ff1p32vn40c_rcbest
if {[get_scenario func_ff1p32vn40c_rcbest -quiet] == ""} {
        if {[get_modes func -quiet] == ""} {
                create_mode func
        }
        if {[get_corner ff1p32vn40c_rcbest -quiet] == ""} {
                create_corner ff1p32vn40c_rcbest
        }

	create_scenario -mode func -corner ff1p32vn40c_rcbest -name func_ff1p32vn40c_rcbest
	
	read_parasitic_tech -layermap $itf_tluplus_map -tlup $icc2rc_tech(rcbest)
        set_parasitic_parameters -corners ff1p32vn40c_rcbest -late_spec HLMC_cl055lp_1p7m_1tm4x_rcbest.tlup -early_spec HLMC_cl055lp_1p7m_1tm4x_rcbest.tlup

	current_scenario func_ff1p32vn40c_rcbest
	source -echo -verbose $datadir/example1Sram.sdc

##set uncertainty
        if {[regexp {place_opt} $current_step]} {
                set_clock_uncertainty -setup 0.45 [all_clocks]
        } elseif {[regexp {clock_opt_cts} $current_step] } {
                set_clock_uncertainty -setup 0.3 [all_clocks]
                set_clock_uncertainty -hold 0.05 [all_clocks]
        } elseif {[regexp {clock_opt_opto} $current_step] } {
                set_clock_uncertainty -setup 0.28 [all_clocks]
                set_clock_uncertainty -hold 0.05 [all_clocks]
        } elseif {[regexp {route_opt} $current_step] } {
                set_clock_uncertainty -setup 0.15 [all_clocks]
                set_clock_uncertainty -hold 0.04 [all_clocks]
        }

        set_max_transition 0.08 [get_clock *] -clock_path
        set_max_transition 0.32 [get_clock *] -data_path

        set_operating_conditions -analysis_type on_chip_variation 
	set_timing_derate -late -clock 1.151
	set_timing_derate -early -clock 1

        set_voltage 1.32 -min 1.32 -object_list {VDD} -corner ff1p32vn40c_rcbest
        set_voltage 0 -object_list {VSS}
        set_temperature -40 -corners ff1p32vn40c_rcbest
        set_process_label ff1p32vn40c


	if {[string match $current_step "place_opt"] || [string match $current_step "clock_opt_cts"]} {
        set_scenario_status func_ff1p32vn40c_rcbest -active false -setup true -hold false -max_capacitance true -max_transition true -min_capacitance true -leakage_power false -dynamic_power false
        } else {
        set_scenario_status func_ff1p32vn40c_rcbest -active true -setup true -hold true -max_capacitance true -max_transition true -min_capacitance true -leakage_power false -dynamic_power false
        }

}

