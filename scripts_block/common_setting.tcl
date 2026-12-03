##design name
set design "example1Sram"

##work path
set workpath "/home/centos/EE291F/icc2"
set scriptpath "/home/centos/EE291F/icc2/scripts_block"

##library path
set sharepath "/mnt/nfs_share/EE291F"
##input 
set datadir "$sharepath/input"

##input netlist
set import_netlists ""
lappend import_netlists "$sharepath/input/example1Sram_netlist.v"

##techfile
set synopsys_tech_tf "$sharepath/tech/HL055P_7M6X1T4_RDL.tf"

##std cell and mem ndm
set ndm_files ""
lappend ndm_files "$sharepath/library/ndm/std/M31GPSC900HL055PR.ndm"
lappend ndm_files "$sharepath/library/ndm/std/M31GPSC900HL055PL.ndm"
lappend ndm_files "$sharepath/library/ndm/mem/mem55lpw128d16sp.ndm"


##std cell and mem lef
set lef_files ""
lappend lef_files "$sharepath/library/lef/std/M31GPSC900HL055PR.lef"
lappend lef_files "$sharepath/library/lef/mem/mem55lpw128d16sp.lef"

##rc file
set starrc_file(cbest) ""
set starrc_file(cworst) ""
set icc2rc_tech(rcbest) "$sharepath/library/tlup/HLMC_cl055lp_1p7m_1tm4x_rcbest.tlup"
set icc2rc_tech(rcworst) "$sharepath/library/tlup/HLMC_cl055lp_1p7m_1tm4x_rcworst.tlup"
set itf_tluplus_map "$sharepath/library/tlup/tech2itf"

##scenario of each step
set default_scenarios "func_ss1p08v125c_rcworst"
set placeopt_scenarios "func_ss1p08v125c_rcworst"
set cts_scenarios "func_ss1p08v125c_rcworst"
set clockopt_scenarios "func_ss1p08v125c_rcworst func_ff1p32vn40c_rcbest"
set routeopt_scenarios "func_ss1p08v125c_rcworst func_ff1p32vn40c_rcbest"

##cells type settings
set decapcell_ref "*/FILLERC32CR9 */FILLERC16CR9 */FILLERC8CR9"
set fillers_ref "*/FILLER32AR9 */FILLER16AR9 */FILLER8AR9 */FILLER4AR9 */FILLER3AR9  */FILLER2AR9 */FILLER1AR9"
set tapcell_ref "*/TAP01CR9"
set tielcell_ref "*/TIE0X4CR9"
set tiehcell_ref "*/TIE1X4CR9"

set dontuse_ref " \
		*DEL* \
		*FILL* \
		*ANT* \
		*TAP* \
                *CLK* \
		*X20AR9 \
                *X05AR9 \
		*TIE0* \
		*TIE1* \
		*G* \
                "
