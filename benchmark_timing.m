function tm = benchmark_timing(pv, cfg, nReps, quiet)
%BENCHMARK_TIMING  Genuine computation time of every controller variant, identical conditions.
%   tm = benchmark_timing(pv, cfg)            300 repetitions, prints table, saves CSV
%   tm = benchmark_timing(pv, cfg, 500)       more repetitions
%   tm = benchmark_timing(pv, cfg, 3, true)   quick check, no printing/CSV (used by selftest)
%
%   Variants (9): for P&O, INC and Adaptive INC
%     (orig)       original code, struct state, local clamp function   (mppt_*_legacy)
%     (optimized)  struct state, inlined comparisons                    (mppt_*)
%     (fast)       scalar persistent state, no struct passed/returned   (mppt_*_fast)
%   All nine produce bit-identical Vref for identical inputs.
%
%   What is timed: tic ... toc wraps ONLY a loop of n controller calls. The emulator,
%   metric code, plotting and storage are outside it.
%   Identical conditions: one closed-loop run of the ORIGINAL controller records the (v,i)
%   inputs per algorithm; every variant of that algorithm replays exactly those inputs.
%   Correctness gate: each variant's replayed Vref must equal the recorded original Vref
%   exactly (isequal). A variant failing the gate is flagged and must not be reported.
%   Reliability: warm-up repetitions discarded; variants interleaved inside each repetition
%   (drift hits all equally); median with 25th/75th percentile and minimum reported; an
%   empty-function "harness floor" is measured and reported separately, never silently
%   subtracted. Unit: microseconds per controller call. Machine/MATLAB-version specific.

if nargin < 3 || isempty(nReps), nReps = 300; end
if nargin < 4 || isempty(quiet), quiet = false; end
nWarm  = 30;
n      = cfg.sim.nSamples;
pvm    = pv_static_emulator(pv);
vstart = 0.5 * pv.Voc;

% name, handle, kind (1 = struct state, 2 = persistent scalar state), algorithm group
C = {
    'P&O (orig)',           @mppt_po_legacy,    1, 1
    'P&O (optimized)',      @mppt_po,           1, 1
    'P&O (fast)',           @mppt_po_fast,      2, 1
    'INC (orig)',           @mppt_inc_legacy,   1, 2
    'INC (optimized)',      @mppt_inc,          1, 2
    'INC (fast)',           @mppt_inc_fast,     2, 2
    'Adaptive INC (orig)',      @mppt_aincv_legacy, 1, 3
    'Adaptive INC (optimized)', @mppt_aincv,        1, 3
    'Adaptive INC (fast)',      @mppt_aincv_fast,   2, 3 };
nV   = size(C, 1);
legacy = {@mppt_po_legacy, @mppt_inc_legacy, @mppt_aincv_legacy};
stepV  = [2 2 NaN];                                   % fixed step for P&O / INC (as in fig2)

sc = cfg.sim;  sc.noise_pct = 0;
vin = cell(3, 1);  iin = cell(3, 1);  ccs = cell(3, 1);  vrefRec = cell(3, 1);
for g = 1:3
    cc = cfg.ctrl;
    if ~isnan(stepV(g)), cc.dV = stepV(g); end
    r = simulate_mppt_static(legacy{g}, cc, pvm, vstart, sc);   % emulator used here, untimed
    cc.Vinit = vstart;
    ccs{g} = cc;  vin{g} = r.v;  iin{g} = r.i;  vrefRec{g} = r.vref;
end

% ---- correctness gate ---------------------------------------------------------
verified = true(nV, 1);
for c = 1:nV
    g = C{c, 4};  fcn = C{c, 2};
    vr = zeros(n, 1);
    if C{c, 3} == 1
        st = mppt_init_state();
        for k = 1:n
            [vr(k), st] = fcn(vin{g}(k), iin{g}(k), st, ccs{g});
        end
    else
        fcn();                                          % reset persistent state
        for k = 1:n
            vr(k) = fcn(vin{g}(k), iin{g}(k), ccs{g});
        end
    end
    verified(c) = isequal(vr, vrefRec{g});
end

% ---- timing -------------------------------------------------------------------
T      = zeros(nReps, nV);
floorT = zeros(nReps, 1);
for rep = -nWarm + 1 : nReps
    for c = 1:nV
        g = C{c, 4};
        if C{c, 3} == 1
            t = time_struct(C{c, 2}, ccs{g}, vin{g}, iin{g}, n);
        else
            t = time_fast(C{c, 2}, ccs{g}, vin{g}, iin{g}, n);
        end
        if rep >= 1, T(rep, c) = 1e6 * t / n; end
    end
    t = time_struct(@null_ctrl, ccs{1}, vin{1}, iin{1}, n);
    if rep >= 1, floorT(rep) = 1e6 * t / n; end
end

tm.names    = C(:, 1);
tm.group    = cell2mat(C(:, 4));
tm.us       = T;
tm.median   = median(T, 1).';
tm.q25      = quantile_(T, 0.25).';
tm.q75      = quantile_(T, 0.75).';
tm.min      = min(T, [], 1).';
tm.floor    = median(floorT);
tm.net      = tm.median - tm.floor;
tm.verified = verified;
tm.nReps    = nReps;
tm.nCalls   = n;
tm.matlab   = version;
tm.speedupOpt  = zeros(3, 1);     % median(orig) / median(optimized)
tm.speedupFast = zeros(3, 1);     % median(orig) / median(fast)
for g = 1:3
    b = 3 * g - 2;
    tm.speedupOpt(g)  = tm.median(b) / tm.median(b + 1);
    tm.speedupFast(g) = tm.median(b) / tm.median(b + 2);
end
[~, ord] = sort(tm.median);
tm.fastest = tm.names{ord(1)};
tm.fastestSeparated = tm.q75(ord(1)) < tm.q25(ord(2));   % IQRs do not overlap

if ~quiet
    fprintf('\n=== CONTROLLER COMPUTATION TIME (tic/toc around controller calls only) ===\n');
    fprintf('%d timed repetitions x %d calls, %d warm-up repetitions discarded. Runtime: %s\n', nReps, n, nWarm, version);
    fprintf('%-26s %10s %10s %10s %10s %10s %12s %9s\n', 'Variant', 'median us', 'q25 us', 'q75 us', 'min us', 'net us', 'median s', 'verified');
    for c = 1:nV
        fprintf('%-26s %10.4f %10.4f %10.4f %10.4f %10.4f %12.3e %9d\n', tm.names{c}, tm.median(c), tm.q25(c), ...
                tm.q75(c), tm.min(c), tm.net(c), tm.median(c) * 1e-6, verified(c));
    end
    fprintf('Harness floor (loop + call, no algorithm): %.4f us per call\n', tm.floor);
    fprintf('Speed-up vs original (median ratio):  optimized  P&O %.2fx  INC %.2fx  AdaptiveINC %.2fx\n', tm.speedupOpt);
    fprintf('                                      fast       P&O %.2fx  INC %.2fx  AdaptiveINC %.2fx\n', tm.speedupFast);
    fprintf('Fastest variant measured here: %s (%.4f us per call)\n', tm.fastest, tm.median(ord(1)));
    if ~tm.fastestSeparated
        fprintf('NOTE: its 25-75%% range overlaps the next variant, so the ranking of the top two is not clear-cut.\n');
    end
    fprintf('Values are specific to this computer and MATLAB version; quote them with that context.\n');
    if ~all(verified)
        warning('benchmark_timing:verify', 'A variant did not reproduce the original Vref. Do not use its timing.');
    end

    here = fileparts(mfilename('fullpath'));
    outDir = fullfile(here, cfg.outDir);
    if ~exist(outDir, 'dir'), mkdir(outDir); end
    fid = fopen(fullfile(outDir, 'timing_results.csv'), 'w');
    fprintf(fid, 'variant,median_us_per_call,q25_us,q75_us,min_us,harness_floor_us,net_us,median_seconds_per_call,verified,reps,calls_per_rep,runtime\n');
    for c = 1:nV
        fprintf(fid, '%s,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.4e,%d,%d,%d,%s\n', tm.names{c}, tm.median(c), tm.q25(c), ...
                tm.q75(c), tm.min(c), tm.floor, tm.net(c), tm.median(c) * 1e-6, verified(c), nReps, n, version);
    end
    fclose(fid);
    fid = fopen(fullfile(outDir, 'timing_raw_us.csv'), 'w');       % every repetition, for audit
    fprintf(fid, '%s\n', strjoin(tm.names.', ','));
    for r = 1:nReps
        fprintf(fid, '%s\n', strjoin(arrayfun(@(x) sprintf('%.5f', x), T(r, :), 'UniformOutput', false), ','));
    end
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(outDir, 'timing_results.csv'));
end
end

function t = time_struct(fcn, cc, v, i, n)
st = mppt_init_state();
vr = 0;
tic;
for k = 1:n
    [vr, st] = fcn(v(k), i(k), st, cc);
end
t = toc;
if isnan(vr), t = NaN; end      % uses vr after the timer so the call cannot be skipped
end

function t = time_fast(fcn, cc, v, i, n)
fcn();                          % reset persistent state (outside the timer)
vr = 0;
tic;
for k = 1:n
    vr = fcn(v(k), i(k), cc);
end
t = toc;
if isnan(vr), t = NaN; end
end

function [vref, st] = null_ctrl(v, ~, st, ~)
vref = v;                       % does nothing: loop + call cost only
end

function q = quantile_(X, p)
S = sort(X, 1);
n = size(S, 1);
pos = 1 + (n - 1) * p;
lo = floor(pos);  hi = ceil(pos);  f = pos - lo;
q = S(lo, :) .* (1 - f) + S(hi, :) .* f;
end
