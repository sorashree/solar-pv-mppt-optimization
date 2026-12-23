function selftest_round1(dataFile)
%SELFTEST_ROUND1  Quick checks that the code does what it claims. Run after any edit.
%   Prints PASS or FAIL per check. Takes a few seconds. No figures.
%   These tests check the code and the static-curve logic only. They are not a
%   validation of any real converter or PV model.

if nargin < 1 || isempty(dataFile), dataFile = 'Makeathon.xlsx'; end
here = fileparts(mfilename('fullpath'));  addpath(here);

cfg0 = config_round1();  cfg0.makePlots = false;
pv   = analyze_pv_data(dataFile, cfg0);
cfg  = config_round1(pv);  cfg.makePlots = false;
pvm  = pv_static_emulator(pv);
nFail = 0;

% 1. Key numbers against a brute-force recomputation from the raw file
[I, V] = read_pv_file(dataFile);
[Pbf, kbf] = max(I .* V);
ok = abs(Pbf - pv.Pmpp) < 1e-9 && abs(V(kbf) - pv.Vmpp) < 1e-9 && abs(I(kbf) - pv.Impp) < 1e-9;
nFail = nFail + report('Pmpp, Vmpp, Impp match brute-force search of the file', ok);
ok = abs(pv.Voc - V(find(I == min(I), 1))) < 1e-12 && abs(pv.Isc - max(I)) < 1e-9;
nFail = nFail + report('Voc and Isc match the file end points', ok);

% 2. Emulator reproduces the data
rows = round(linspace(1, numel(pv.I) - 1, 200));
err = max(abs(pvm.iOfV(pv.V(rows)) - pv.I(rows)));
nFail = nFail + report(sprintf('Emulator reproduces data (max error %.2e A)', err), err < 2e-3);

% 3. Every controller reaches the MPP from every start
names = {'P&O', 'INC', 'AdaptiveINC'};
fcns  = {@mppt_po, @mppt_inc, @mppt_aincv};
for c = 1:3
    worst = 100;  vErr = 0;
    for s = 1:numel(cfg.startFractions)
        r = simulate_mppt_static(fcns{c}, cfg.ctrl, pvm, cfg.startFractions(s) * pv.Voc, cfg.sim);
        m = evaluate_performance(r, pv, cfg.sim, NaN);
        worst = min(worst, m.eta_ss);  vErr = max(vErr, abs(m.Vss_err));
    end
    nFail = nFail + report(sprintf('%s settles at the MPP from all starts (worst eta_ss %.3f %%, |Vss err| %.2f V)', ...
                           names{c}, worst, vErr), worst > 99.9 && vErr < 3);
end

% 4. Simulink voltage-reference wrapper gives the same output as the function
cc = cfg.ctrl;  cc.Vinit = cfg.ctrl.Vinit;
clear mppt_block_voltage_ref
st = mppt_init_state();  vop1 = cc.Vinit;  vop2 = cc.Vinit;  maxd = 0;
for k = 1:300
    [a, st] = mppt_aincv(vop1, pvm.iOfV(vop1), st, cc);
    b = mppt_block_voltage_ref(vop2, pvm.iOfV(vop2), cc.Vinit, cc.Vmin, cc.Vmax, cc.dVinit, ...
                               cc.N, cc.dVmin, cc.dVmax, cc.eps_inc);
    maxd = max(maxd, abs(a - b));
    vop1 = a;  vop2 = b;
end
nFail = nFail + report(sprintf('Block wrapper (voltage ref) matches mppt_aincv (max diff %.1e V)', maxd), maxd < 1e-9);

% 5. Duty wrapper algebra on a toy static map (TEST NUMBERS ONLY, not a converter model)
clear mppt_block_duty
Dinit = 0.40;  dVdD = -700;  V0 = 0.8 * pv.Voc;     % toy numbers for the check
D = Dinit;  Dmin = 0.10;  Dmax = 0.90;
for k = 1:400
    vop = V0 + dVdD * (D - Dinit);
    D = mppt_block_duty(vop, pvm.iOfV(vop), Dinit, Dmin, Dmax, dVdD, cc.N, cc.dVmin, cc.dVmax, cc.eps_inc, cc.dVinit);
end
vfin = V0 + dVdD * (D - Dinit);
nFail = nFail + report(sprintf('Duty wrapper settles at Vmpp on a toy map (final V %.2f, Vmpp %.2f)', vfin, pv.Vmpp), ...
                       abs(vfin - pv.Vmpp) < 3 && D >= Dmin && D <= Dmax);

clear mppt_block_duty
D = Dinit;  Dmax2 = Dinit - 0.005;                  % forces the upper clamp to bind
for k = 1:100
    vop = V0 + dVdD * (D - Dinit);
    D = mppt_block_duty(vop, pvm.iOfV(vop), Dinit, 0.10, Dmax2, dVdD, cc.N, cc.dVmin, cc.dVmax, cc.eps_inc, cc.dVinit);
end
nFail = nFail + report('Duty wrapper respects Dmin/Dmax', D <= Dmax2 + 1e-12);

% 6. Optimized controllers are bit-identical to the original (legacy) versions
pairs = {@mppt_po, @mppt_po_legacy, 'P&O'; @mppt_inc, @mppt_inc_legacy, 'INC'; @mppt_aincv, @mppt_aincv_legacy, 'AdaptiveINC'};
scn = cfg.sim;  scn.noise_pct = 0.1;
for c = 1:3
    same = true;
    for s = 1:numel(cfg.startFractions)
        for dvx = [0.5 2 5]
            ccx = cfg.ctrl;  ccx.dV = dvx;
            ra = simulate_mppt_static(pairs{c, 1}, ccx, pvm, cfg.startFractions(s) * pv.Voc, cfg.sim);
            rb = simulate_mppt_static(pairs{c, 2}, ccx, pvm, cfg.startFractions(s) * pv.Voc, cfg.sim);
            same = same && isequal(ra.vref, rb.vref) && isequal(ra.p, rb.p);
            if exist('rng') > 0, rng(7); else, randn('state', 7); end %#ok<EXIST>
            ra = simulate_mppt_static(pairs{c, 1}, ccx, pvm, cfg.startFractions(s) * pv.Voc, scn);
            if exist('rng') > 0, rng(7); else, randn('state', 7); end %#ok<EXIST>
            rb = simulate_mppt_static(pairs{c, 2}, ccx, pvm, cfg.startFractions(s) * pv.Voc, scn);
            same = same && isequal(ra.vref, rb.vref);
        end
    end
    nFail = nFail + report(sprintf('%s optimized output identical to original (clean and noisy inputs)', pairs{c, 3}), same);
end

% 7. MPP verification: refined maximum agrees with the file maximum, single peak
nFail = nFail + report(sprintf('Refined MPP matches file maximum (%.2e %%) and P-V has %d peak', pv.quality.PmppDiffPct, pv.quality.nPeaks), ...
                       abs(pv.quality.PmppDiffPct) < 1e-3 && pv.quality.nPeaks == 1);

% 8. Efficiency can never exceed 100 % (emulator does not create power)
mx = 0;
for s = 1:numel(cfg.startFractions)
    r = simulate_mppt_static(@mppt_aincv, cfg.ctrl, pvm, cfg.startFractions(s) * pv.Voc, cfg.sim);
    mx = max(mx, max(r.p) / pv.Pmpp);
end
nFail = nFail + report(sprintf('Max extracted power / Pmpp = %.9f (must be <= 1)', mx), mx <= 1 + 1e-9);

% 9. Timing harness: replay reproduces closed-loop output for every variant (3 reps only)
tmq = benchmark_timing(pv, cfg, 3, true);
nFail = nFail + report('Timing harness verified for all 9 controller variants', all(tmq.verified));

% 10. Fast (persistent-state) variants identical to the original on clean and noisy inputs
fastF = {@mppt_po_fast, @mppt_inc_fast, @mppt_aincv_fast};
for c = 1:3
    same = true;
    for s = 1:numel(cfg.startFractions)
        ccx = cfg.ctrl;
        ra = simulate_mppt_static(pairs{c, 2}, ccx, pvm, cfg.startFractions(s) * pv.Voc, cfg.sim);
        rb = run_fast(fastF{c}, ccx, pvm, cfg.startFractions(s) * pv.Voc, cfg.sim);
        same = same && isequal(ra.vref, rb.vref) && isequal(ra.p, rb.p);
        if exist('rng') > 0, rng(7); else, randn('state', 7); end %#ok<EXIST>
        ra = simulate_mppt_static(pairs{c, 2}, ccx, pvm, cfg.startFractions(s) * pv.Voc, scn);
        if exist('rng') > 0, rng(7); else, randn('state', 7); end %#ok<EXIST>
        rb = run_fast(fastF{c}, ccx, pvm, cfg.startFractions(s) * pv.Voc, scn);
        same = same && isequal(ra.vref, rb.vref);
    end
    nFail = nFail + report(sprintf('%s fast variant identical to original (clean and noisy inputs)', pairs{c, 3}), same);
end

% 11. Regression: run_comparison reproduces the baseline numbers of the ORIGINAL code
%     (baseline = octave_run_log.txt, printed to 3-4 decimals, independently reproduced in Python)
%     columns: eta_total, eta_ss, settle1, settle01, |Vss err|, rippleV, rippleP%
G = [ 94.044 99.9995 538 564   0.138  1.000 0.0015
      98.430 99.9925 136 143   0.138  4.000 0.0176
      99.262 99.9457  56 NaN   2.138 10.000 0.1877
      94.044 99.9999 538 564   0.362  0.000 0.0000
      98.430 99.9925 136 143   0.138  4.000 0.0176
      99.281 99.9645  56 799   2.138 10.000 0.1370
      99.533 99.9997  39  43   0.320  0.000 0.0000 ];
cfgR = cfg;  cfgR.makePlots = false;
cmpR = run_comparison(pv, cfgR);
tolR = [6e-4 6e-5 0 0 6e-4 6e-4 6e-5];
okR = true;
for r = 1:7
    for q = 1:7
        a = cmpR.table(r, q);  g = G(r, q);
        if isnan(g) || isnan(a)
            okR = okR && (isnan(g) && isnan(a));
        else
            okR = okR && abs(a - g) <= tolR(q) + 1e-12;
        end
    end
end
nFail = nFail + report('Comparison table matches the original-code baseline (7 methods x 7 metrics)', okR);


if nFail == 0
    fprintf('\nAll checks passed.\n');
else
    fprintf('\n%d check(s) FAILED. Read the lines above.\n', nFail);
end
end

function f = report(msg, ok)
if ok, fprintf('PASS  %s\n', msg); f = 0;
else,  fprintf('FAIL  %s\n', msg); f = 1; end
end

function r = run_fast(fcn, cc, pvm, vstart, simcfg)
% Closed-loop run of a persistent-state controller; same loop as simulate_mppt_static.
n = simcfg.nSamples;
cc.Vinit = vstart;
fcn();
vop = vstart;
r.v = zeros(n, 1);  r.i = zeros(n, 1);  r.p = zeros(n, 1);  r.vref = zeros(n, 1);
for k = 1:n
    iop = pvm.iOfV(vop);
    vm = vop;  im = iop;
    if simcfg.noise_pct > 0
        vm = vop * (1 + simcfg.noise_pct / 100 * randn());
        im = iop * (1 + simcfg.noise_pct / 100 * randn());
    end
    vref = fcn(vm, im, cc);
    r.v(k) = vop;  r.i(k) = iop;  r.p(k) = vop * iop;  r.vref(k) = vref;
    vop = vop + simcfg.alpha * (vref - vop);
end
end
