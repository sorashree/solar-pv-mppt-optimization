function best = tune_aincv(pv, cfg)
%TUNE_AINCV  Grid search for the adaptive INC gain on the supplied static curve.
%   Keeps only settings that stay settled with ripple under 0.01 % of Pmpp both
%   with an ideal voltage loop (alpha = 1) and a sluggish one (alpha = 0.5),
%   then picks the one with the fastest worst-case settling to 0.1 %.
%   Caution: tuning and testing use the same curve, so results are optimistic.
%   Re-run this on the faculty model's own P-V curve.

pvm    = pv_static_emulator(pv);
Ngrid  = [0.05 0.10 0.20 0.30 0.50];
dVmaxG = [5 10];
alphaG = [1 0.5];

bestScore = inf;
best = struct('N', NaN, 'dVmax', NaN, 'worstSettle', NaN, 'meanSettle', NaN);
nTried = 0;  nValid = 0;
fprintf('%6s %8s %14s %14s %s\n', 'N', 'dVmax', 'worst settle', 'mean settle', 'valid');
for a = 1:numel(Ngrid)
  for b = 1:numel(dVmaxG)
    cc = cfg.ctrl;
    cc.N = Ngrid(a);  cc.dVmax = dVmaxG(b);
    s01 = zeros(1, numel(cfg.startFractions));
    ok = true;
    for ia = 1:numel(alphaG)
      sc = cfg.sim;  sc.alpha = alphaG(ia);
      for s = 1:numel(cfg.startFractions)
        res = simulate_mppt_static(@mppt_aincv, cc, pvm, cfg.startFractions(s)*pv.Voc, sc);
        m = evaluate_performance(res, pv, sc, NaN);
        if isnan(m.settle01) || m.rippleP_pct > 0.01
            ok = false;
        end
        if ia == 1, s01(s) = m.settle01; end
      end
    end
    nTried = nTried + 1;
    fprintf('%6.2f %8.1f %14g %14.1f %d\n', cc.N, cc.dVmax, max(s01), mean(s01), ok);
    if ok
      nValid = nValid + 1;
      score = max(s01) + 0.01 * mean(s01);
      if score < bestScore
        bestScore = score;
        best.N = cc.N;  best.dVmax = cc.dVmax;
        best.worstSettle = max(s01);  best.meanSettle = mean(s01);
      end
    end
  end
end
fprintf('Tuning: %d settings tried, %d valid.\n', nTried, nValid);
if nValid > 0
    fprintf('Fastest valid: N = %.2f, dVmax = %.1f V (worst-case settle to 0.1%% = %g samples)\n', ...
            best.N, best.dVmax, best.worstSettle);
end
end
