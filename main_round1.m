function main_round1(dataFile, preset, makePlots, nReps)
%MAIN_ROUND1  Run the whole Level 1 workflow (uniform irradiance).
%   main_round1                      -> uses Makeathon.xlsx and the 'clean' preset
%   main_round1('Makeathon.xlsx')
%   main_round1('Makeathon.xlsx', 'noisy')
%   main_round1('Makeathon.xlsx', 'clean', false)   -> no figures
%   main_round1('Makeathon.xlsx', 'clean', true, 500) -> 500 timing repetitions (default 300)
%
%   Steps: 1) analyse data  2) compare P&O / INC / adaptive INC on the static curve
%          3) assumed-noise stress test  4) controller computation-time benchmark
%          5) presentation figures 4-8  6) print what to connect in the faculty model.
%   The Excel file is a STATIC curve. Nothing here validates a real-time system.

if nargin < 1 || isempty(dataFile), dataFile = 'Makeathon.xlsx'; end
if nargin < 2 || isempty(preset),   preset   = 'clean';           end
if nargin < 3 || isempty(makePlots), makePlots = true;            end
if nargin < 4 || isempty(nReps),     nReps     = 300;             end

here = fileparts(mfilename('fullpath'));
addpath(here);

cfg0 = config_round1();
cfg0.makePlots = makePlots;
pv   = analyze_pv_data(dataFile, cfg0);
cfg  = config_round1(pv, preset);
cfg.makePlots = makePlots;

cmp  = run_comparison(pv, cfg);
nz   = run_noise_test(pv, cfg);
tm   = benchmark_timing(pv, cfg, nReps);
if makePlots
    make_report_figures(pv, cfg, cmp, tm);
end

% ---------------- Four separate comparisons (all values from the runs above) ------------
T = cmp.table;   % cols: 1 eta_total, 2 eta_ss, 3 settle1, 4 settle01, 5 |Vss err|, 6 rippleV, 7 rippleP%
fprintf('\n=== 1) TRACKING ACCURACY (noise-free, mean over 5 starts) ===\n');
fprintf('%-13s %12s %12s %12s\n', 'Method', 'eta_total %', 'eta_ss %', '|Vss err| V');
for c = 1:numel(cmp.names), fprintf('%-13s %12.3f %12.4f %12.3f\n', cmp.names{c}, T(c, 1), T(c, 2), T(c, 5)); end
fprintf('\n=== 2) CONVERGENCE (samples; worst case over 5 starts) ===\n');
fprintf('%-13s %14s %14s\n', 'Method', 'settle to 1 %', 'settle to 0.1 %');
for c = 1:numel(cmp.names), fprintf('%-13s %14g %14g\n', cmp.names{c}, T(c, 3), T(c, 4)); end
fprintf('\n=== 3) STABILITY ===\n');
fprintf('Noise-free steady-state ripple (worst over starts):\n');
fprintf('%-13s %14s %14s\n', 'Method', 'rippleV pp [V]', 'rippleP pp [%]');
for c = 1:numel(cmp.names), fprintf('%-13s %14.3f %14.4f\n', cmp.names{c}, T(c, 6), T(c, 7)); end
fprintf('With assumed measurement noise (see run_noise_test): eta_ss min / rippleP worst\n');
for c = 1:numel(nz.names), fprintf('%-15s %10.3f %10.3f\n', nz.names{c}, nz.table(c, 3), nz.table(c, 4)); end
fprintf('\n=== 4) COMPUTATION TIME (median, microseconds per call; all outputs verified identical) ===\n');
fprintf('%-14s %12s %12s %12s\n', 'Algorithm', 'original', 'optimized', 'fast');
algN = {'P&O', 'INC', 'Adaptive INC'};
for g = 1:3, b = 3 * g - 2; fprintf('%-14s %12.4f %12.4f %12.4f\n', algN{g}, tm.median(b), tm.median(b + 1), tm.median(b + 2)); end
fprintf('Fastest variant measured: %s\n', tm.fastest);
[~, bE] = max(T(:, 1));
s1 = T(:, 3);  s1(isnan(s1)) = inf;  [~, bS] = min(s1);
[~, bR] = min(T(:, 7));
fprintf('\n=== BEST PER CRITERION ===\n');
fprintf('Highest mean tracking efficiency : %s\n', cmp.names{bE});
fprintf('Fastest worst-case 1%% settling   : %s\n', cmp.names{bS});
fprintf('Lowest steady-state power ripple : %s\n', cmp.names{bR});
fprintf('Lowest computation time          : %s\n', tm.fastest);

fprintf('\n=== CONTROLLER INTERFACE (connect these in the faculty model) ===\n');
fprintf('Selected algorithm : Adaptive variable-step Incremental Conductance (%s preset)\n', preset);
fprintf('Inputs             : measured PV voltage v [V], measured PV current i [A]\n');
fprintf('Output (default)   : voltage reference Vref [V]  -> feed the converter voltage loop\n');
fprintf('Output (optional)  : duty D -> mppt_block_duty.m, needs dVdD [V per unit duty]\n');
fprintf('Still unknown      : sample time Ts, converter type, signal names, Vref/duty limits\n');
fprintf('Settings in use    : N=%.2f  dVmin=%.2f V  dVmax=%.1f V  eps_inc=%.0e A/V  Vinit=%.1f V\n', ...
        cfg.ctrl.N, cfg.ctrl.dVmin, cfg.ctrl.dVmax, cfg.ctrl.eps_inc, cfg.ctrl.Vinit);
fprintf('Results folder     : %s\n', fullfile(here, cfg.outDir));
end
