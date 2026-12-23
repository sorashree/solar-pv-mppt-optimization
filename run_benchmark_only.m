function tm = run_benchmark_only(nReps, dataFile)
%RUN_BENCHMARK_ONLY  Reproducible timing benchmark of all 9 controller variants (no figures).
%   tm = run_benchmark_only          500 repetitions on Makeathon.xlsx
%   tm = run_benchmark_only(1000)    more repetitions
%   Writes results/timing_results.csv and results/timing_raw_us.csv (every repetition).
%   Tip: close other programs, run twice, use the second run.
if nargin < 1 || isempty(nReps), nReps = 500; end
if nargin < 2 || isempty(dataFile), dataFile = 'Makeathon.xlsx'; end
here = fileparts(mfilename('fullpath'));  addpath(here);
cfg0 = config_round1();  cfg0.makePlots = false;
pv   = analyze_pv_data(dataFile, cfg0);
cfg  = config_round1(pv);  cfg.makePlots = false;
tm   = benchmark_timing(pv, cfg, nReps);
end
