// The parts of the testbench, from the smallest to the largest. Read it from top
// to bottom; the lesson page has a picture of how they fit together.
package fifo_uvm_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    localparam int DEPTH = 16;

    // What the FIFO says about itself in one clock cycle.
    typedef struct packed {
        logic       in_ready, out_valid;
        logic [4:0] count;
    } fifo_state;

    // ---- What moves around: one clock cycle of wishes ----
    class fifo_item extends uvm_sequence_item;
        rand bit [7:0] data;
        rand bit       write, read;
        rand int       write_percent, read_percent;
        constraint how_often {
            write_percent inside {[0:100]};
            read_percent  inside {[0:100]};
            write dist {1 := write_percent, 0 := 100 - write_percent};
            read  dist {1 := read_percent,  0 := 100 - read_percent};
        }
        `uvm_object_utils_begin(fifo_item)
            `uvm_field_int(data,  UVM_ALL_ON)
            `uvm_field_int(write, UVM_ALL_ON)
            `uvm_field_int(read,  UVM_ALL_ON)
        `uvm_object_utils_end
        function new(string name = "fifo_item"); super.new(name); endfunction
    endclass

    // ---- A sequence decides what happens. It knows nothing about wires. ----
    class fifo_sequence extends uvm_sequence #(fifo_item);
        `uvm_object_utils(fifo_sequence)
        int cycles = 200, writes = 50, reads = 50;                  // in per cent
        function new(string name = "fifo_sequence"); super.new(name); endfunction
        task body();
            repeat (cycles) begin
                fifo_item item = fifo_item::type_id::create("item");
                start_item(item);
                if (!item.randomize() with { write_percent == local::writes; read_percent == local::reads; })
                    `uvm_fatal("RANDOM", "the constraints contradict each other")
                finish_item(item);
            end
        endtask
    endclass

    // ---- The driver turns wishes into signals. ----
    class fifo_driver extends uvm_driver #(fifo_item);
        `uvm_component_utils(fifo_driver)
        virtual fifo_if vif;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif)) `uvm_fatal("NOVIF", "no interface")
        endfunction
        task run_phase(uvm_phase phase);
            vif.drive.rst       <= 1'b1;
            vif.drive.in_valid  <= 1'b0;
            vif.drive.out_ready <= 1'b0;
            repeat (3) @(vif.drive);
            vif.drive.rst <= 1'b0;
            forever begin
                seq_item_port.get_next_item(req);
                vif.drive.in_valid  <= req.write;
                vif.drive.in_data   <= req.data;
                vif.drive.out_ready <= req.read;
                @(vif.drive);
                // An offer that was not taken must stay. So wait until there is room. Keep
                // reading now and then meanwhile, or a full FIFO would stay full for ever.
                while (req.write && !vif.drive.in_ready) begin
                    vif.drive.out_ready <= ($urandom_range(99) < req.read_percent);
                    @(vif.drive);
                end
                seq_item_port.item_done();
                vif.drive.in_valid <= 1'b0;
            end
        endtask
    endclass

    // ---- The monitor only watches, and reports what really happened. ----
    class fifo_monitor extends uvm_monitor;
        `uvm_component_utils(fifo_monitor)
        virtual fifo_if vif;
        uvm_analysis_port #(bit [7:0])  written, taken;
        uvm_analysis_port #(fifo_state) state;
        int unsigned level;

        covergroup traffic;
            option.per_instance = 1;
            filling: coverpoint level { bins empty = {0}; bins some = {[1:14]}; bins nearly = {15}; bins full = {16}; }
            action:  coverpoint {vif.watch.in_valid && vif.watch.in_ready, vif.watch.out_valid && vif.watch.out_ready} {
                bins none = {2'b00}; bins read = {2'b01}; bins write = {2'b10}; bins both = {2'b11}; }
            refused: coverpoint (vif.watch.in_valid && !vif.watch.in_ready) { bins yes = {1}; }
            starved: coverpoint (vif.watch.out_ready && !vif.watch.out_valid) { bins yes = {1}; }
        endgroup

        function new(string name, uvm_component parent);
            super.new(name, parent);
            written = new("written", this);
            taken   = new("taken", this);
            state   = new("state", this);
            traffic = new();
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif)) `uvm_fatal("NOVIF", "no interface")
        endfunction
        task run_phase(uvm_phase phase);
            fifo_state now;
            forever begin
                @(vif.watch);
                if (vif.watch.rst !== 1'b0) continue;
                level = vif.watch.count;
                traffic.sample();
                // First what was true before this clock edge, then what the edge changes. A word
                // cannot come out in the cycle in which it goes in, so "taken" is before "written".
                now.in_ready  = vif.watch.in_ready;
                now.out_valid = vif.watch.out_valid;
                now.count     = vif.watch.count;
                state.write(now);
                if (vif.watch.out_valid && vif.watch.out_ready) taken.write(vif.watch.out_data);
                if (vif.watch.in_valid  && vif.watch.in_ready)  written.write(vif.watch.in_data);
            end
        endtask
        function void report_phase(uvm_phase phase);
            `uvm_info("COVERAGE", $sformatf("%0.1f%% of the interesting situations happened", traffic.get_inst_coverage()), UVM_LOW)
            if (traffic.get_inst_coverage() < 100.0) `uvm_error("COVERAGE", "some situations were never tested")
        endfunction
    endclass

    // ---- The scoreboard knows what should come out, and how full the FIFO must be. ----
    `uvm_analysis_imp_decl(_written)
    `uvm_analysis_imp_decl(_taken)
    `uvm_analysis_imp_decl(_state)
    class fifo_scoreboard extends uvm_scoreboard;
        `uvm_component_utils(fifo_scoreboard)
        uvm_analysis_imp_written #(bit [7:0], fifo_scoreboard) written;
        uvm_analysis_imp_taken   #(bit [7:0], fifo_scoreboard) taken;
        uvm_analysis_imp_state   #(fifo_state, fifo_scoreboard) state;
        bit [7:0] expected [$];
        int       checked;
        function new(string name, uvm_component parent);
            super.new(name, parent);
            written = new("written", this);
            taken   = new("taken", this);
            state   = new("state", this);
        endfunction
        function void write_state(fifo_state now);
            fifo_state want;
            want.in_ready  = (expected.size() < DEPTH);
            want.out_valid = (expected.size() > 0);
            want.count     = 5'(expected.size());
            if (now !== want) `uvm_error("STATE", $sformatf("in_ready %b, out_valid %b, count %0d with %0d words inside",
                now.in_ready, now.out_valid, now.count, expected.size()))
        endfunction
        function void write_written(bit [7:0] data);
            expected.push_back(data);
        endfunction
        function void write_taken(bit [7:0] data);
            bit [7:0] want;
            if (expected.size() == 0) begin
                `uvm_error("ORDER", $sformatf("%h came out, but nothing was in there", data))
                return;
            end
            want = expected.pop_front();
            if (data !== want) `uvm_error("ORDER", $sformatf("%h came out, expected %h", data, want))
            checked++;
        endfunction
        function void report_phase(uvm_phase phase);
            `uvm_info("SCORE", $sformatf("%0d words checked, %0d still inside", checked, expected.size()), UVM_LOW)
            if (checked < 500) `uvm_error("SCORE", "too few words to prove anything")
            if (expected.size() != 0) `uvm_error("SCORE", "some words never came out")
        endfunction
    endclass

    // ---- The agent: everything that belongs to one interface. ----
    class fifo_agent extends uvm_agent;
        `uvm_component_utils(fifo_agent)
        uvm_sequencer #(fifo_item) sequencer;
        fifo_driver  driver;
        fifo_monitor monitor;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            sequencer = uvm_sequencer#(fifo_item)::type_id::create("sequencer", this);
            driver    = fifo_driver::type_id::create("driver", this);
            monitor   = fifo_monitor::type_id::create("monitor", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            driver.seq_item_port.connect(sequencer.seq_item_export);
        endfunction
    endclass

    // ---- The environment: agent and scoreboard, wired together. ----
    class fifo_env extends uvm_env;
        `uvm_component_utils(fifo_env)
        fifo_agent      agent;
        fifo_scoreboard scoreboard;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            agent      = fifo_agent::type_id::create("agent", this);
            scoreboard = fifo_scoreboard::type_id::create("scoreboard", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            agent.monitor.written.connect(scoreboard.written);
            agent.monitor.taken.connect(scoreboard.taken);
            agent.monitor.state.connect(scoreboard.state);
        endfunction
    endclass

    // ---- The test: which sequences, and in which order. ----
    class fifo_test extends uvm_test;
        `uvm_component_utils(fifo_test)
        fifo_env env;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env = fifo_env::type_id::create("env", this);
        endfunction
        task run_phase(uvm_phase phase);
            // How often to write and to read, in per cent. The last one only reads, so the FIFO
            // must be empty at the end.
            int mix [6][2] = '{'{50, 50}, '{90, 20}, '{20, 90}, '{100, 100}, '{70, 60}, '{0, 100}};
            phase.raise_objection(this);
            foreach (mix[i]) begin
                fifo_sequence s = fifo_sequence::type_id::create("s");
                s.writes = mix[i][0];
                s.reads  = mix[i][1];
                `uvm_info("TEST", $sformatf("writing %0d%%, reading %0d%% of the time", s.writes, s.reads), UVM_LOW)
                s.start(env.agent.sequencer);
            end
            phase.drop_objection(this);
        endtask
        function void final_phase(uvm_phase phase);
            uvm_report_server server = uvm_report_server::get_server();
            int bad = server.get_severity_count(UVM_ERROR) + server.get_severity_count(UVM_FATAL);
            if (bad == 0) $display("PASS: fifo_uvm_tb");
            else          $display("FAIL: fifo_uvm_tb (%0d errors)", bad);
        endfunction
    endclass
endpackage
