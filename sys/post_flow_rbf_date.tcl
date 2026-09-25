# Post-flow: copia il RBF generato da Quartus in una copia datata.
#   output_files/BoogieWings.rbf -> output_files/BoogieWings_yyyymmdd.rbf
# Se il nome esiste gia' (piu' build nello stesso giorno): _yyyymmdd_1, _2, ...
# Gira dentro `quartus_sh --flow compile` (POST_FLOW_SCRIPT_FILE). Non tocca
# il BoogieWings.rbf base (quello resta per l'upload MiSTer).

set out_dir "output_files"
set base    "BoogieWings"
set src     "$out_dir/$base.rbf"

if {![file exists $src]} {
    puts "post_flow_rbf_date: $src non trovato, skip"
    return
}

set stamp [clock format [clock seconds] -format %Y%m%d]
set dst   "$out_dir/${base}_${stamp}.rbf"

if {[file exists $dst]} {
    set n 1
    while {[file exists "$out_dir/${base}_${stamp}_${n}.rbf"]} { incr n }
    set dst "$out_dir/${base}_${stamp}_${n}.rbf"
}

file copy -force $src $dst
puts "post_flow_rbf_date: creato $dst"

# ---------------------------------------------------------------------------
# Cammini peggiori: scritti a ogni build, cosi' quando lo slack e' negativo si
# sa SUBITO dove, senza lanciare quartus_sta a mano (che ri-triggera la sintesi
# sopra il fit e lo invalida: vietato).
# ---------------------------------------------------------------------------
if {[catch {
    load_package sta
    project_open $base
    create_timing_netlist -model slow
    read_sdc
    update_timing_netlist
    report_timing -setup -npaths 20 -detail path_only -file "$out_dir/worst_paths.rpt"
    delete_timing_netlist
    project_close
    puts "post_flow: scritto $out_dir/worst_paths.rpt"
} err]} {
    puts "post_flow: report dei cammini non riuscito ($err)"
}
