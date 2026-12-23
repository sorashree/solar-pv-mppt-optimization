function out = run_noise_test(pv, cfg)
%RUN_NOISE_TEST  Optional stress test with ASSUMED measurement noise.
%   The noise level (cfg.noiseTestPct, percent of reading, Gaussian) is NOT from the
%   faculty and NOT a sensor spec. It only shows how each method behaves when the
%   measured v and i are not clean. Replace it with real signal properties later.

pvm = pv_static_emulator(pv);
sc = cfg.sim;  sc.noise_pct = cfg.noiseTestPct;
starts = [0.30 0.50 0.90] * pv.Voc;
seeds = 1:3;

ccClean = cfg.ctrl;
tmp = config_round1(pv, 'noisy');
ccNoisy = tmp.ctrl;                              % the 'noisy' preset
cases = {
    'P&O 2 V',            @mppt_po,    ccClean
    'INC 2 V',            @mppt_inc,   ccClean
    'AdaptInc clean',     @mppt_aincv, ccClean
    'AdaptInc noisy' ,    @mppt_aincv, ccNoisy };
nC = size(cases, 1);

fprintf('\n=== STRESS TEST WITH ASSUMED %.2f %% NOISE (%d starts x %d seeds) ===\n', ...
        cfg.noiseTestPct, numel(starts), numel(seeds));
fprintf('%-15s %9s %9s %9s %9s %9s\n', 'Method', 'eta_tot%', 'eta_ss%', 'eta_ss min', 'rippleP%', 'settle1');
fprintf('%-15s %9s %9s %9s %9s %9s\n', '', 'mean', 'mean', '', 'worst', 'worst');
out.names = cases(:, 1);
out.table = zeros(nC, 5);
for c = 1:nC
    E = []; Tt = []; R = []; S = [];
    for s = 1:numel(starts)
        for sd = seeds
            if exist('rng') > 0, rng(sd); else, randn('state', sd); end %#ok<EXIST>
            r = simulate_mppt_static(cases{c, 2}, cases{c, 3}, pvm, starts(s), sc);
            m = evaluate_performance(r, pv, sc, NaN);
            E(end+1) = m.eta_ss;        %#ok<AGROW>
            Tt(end+1) = m.eta_total;    %#ok<AGROW>
            R(end+1) = m.rippleP_pct;   %#ok<AGROW>
            S(end+1) = m.settle1;       %#ok<AGROW>
        end
    end
    if any(isnan(S)), sw = NaN; else, sw = max(S); end
    out.table(c, :) = [mean(Tt), mean(E), min(E), max(R), sw];
    fprintf('%-15s %9.3f %9.3f %9.3f %9.3f %9g\n', cases{c, 1}, out.table(c, :));
end
fprintf('Noise is assumed, so treat this as a robustness hint, not a measured result.\n');
end
