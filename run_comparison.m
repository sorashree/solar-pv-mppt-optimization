function out = run_comparison(pv, cfg)
%RUN_COMPARISON  P&O vs fixed-step INC vs adaptive INC on the static I-V curve.
%   Noise-free, ideal voltage loop (cfg.sim.alpha). Five starting voltages.
%   Results are in SAMPLES, not seconds, because the MPPT sample time is unknown.
%   This is a decision-logic test on a static curve, not a converter simulation.

pvm = pv_static_emulator(pv);
starts = cfg.startFractions * pv.Voc;
nS = numel(starts);

cases = {
    'P&O 0.5 V',     @mppt_po,    0.5
    'P&O 2 V',       @mppt_po,    2
    'P&O 5 V',       @mppt_po,    5
    'INC 0.5 V',     @mppt_inc,   0.5
    'INC 2 V',       @mppt_inc,   2
    'INC 5 V',       @mppt_inc,   5
    'Adaptive INC',  @mppt_aincv, NaN };
nC = size(cases, 1);

out.names = cases(:, 1);
out.metrics = cell(nC, nS);
out.res     = cell(nC, nS);
for c = 1:nC
    cc = cfg.ctrl;
    if ~isnan(cases{c, 3}), cc.dV = cases{c, 3}; end
    for s = 1:nS
        r = simulate_mppt_static(cases{c, 2}, cc, pvm, starts(s), cfg.sim);
        out.res{c, s}     = r;
        out.metrics{c, s} = evaluate_performance(r, pv, cfg.sim, cfg.Ts_mppt);
    end
end

% ---------------- Summary table (worst case over starts where it matters) --
fprintf('\n=== COMPARISON ON THE STATIC I-V CURVE (noise-free, %d starts, %d samples each) ===\n', nS, cfg.sim.nSamples);
fprintf('%-13s %9s %9s %9s %9s %9s %9s %8s %8s\n', 'Method', 'eta_tot%', 'eta_ss%', ...
        'settle1%', 'settle.1%', '|Vss err|', 'rippleV', 'rippleP%', '');
fprintf('%-13s %9s %9s %9s %9s %9s %9s %8s\n', '', 'mean', 'mean', 'worst', 'worst', 'worst V', 'worst V', 'worst');
T = zeros(nC, 7);
for c = 1:nC
    M = [out.metrics{c, :}];
    T(c, :) = [mean([M.eta_total]), mean([M.eta_ss]), nan_max([M.settle1]), nan_max([M.settle01]), ...
               max(abs([M.Vss_err])), max([M.rippleV]), max([M.rippleP_pct])];
    fprintf('%-13s %9.3f %9.4f %9g %9g %9.3f %9.3f %8.4f\n', cases{c, 1}, T(c, :));
end
fprintf('settle columns = samples until power stays within 1%% / 0.1%% of Pmpp (NaN = never settled in the run).\n');
fprintf('Start voltages (V): %s\n', sprintf('%.1f ', starts));
if isnan(cfg.Ts_mppt)
    fprintf('Sample time unknown, so no seconds are reported.\n');
else
    fprintf('Sample time %.6g s: multiply the settle columns by it.\n', cfg.Ts_mppt);
end
out.table = T;

% ---------------- Save CSV ----------------------------------------------
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, cfg.outDir);
if ~exist(outDir, 'dir'), mkdir(outDir); end
fid = fopen(fullfile(outDir, 'comparison_results.csv'), 'w');
fprintf(fid, 'method,start_V,eta_total_pct,eta_ss_pct,settle_1pct_samples,settle_0p1pct_samples,Vss_err_V,rippleV_pp,rippleP_pp_pct\n');
for c = 1:nC
    for s = 1:nS
        m = out.metrics{c, s};
        fprintf(fid, '%s,%.2f,%.4f,%.4f,%g,%g,%.4f,%.4f,%.5f\n', cases{c, 1}, starts(s), ...
                m.eta_total, m.eta_ss, m.settle1, m.settle01, m.Vss_err, m.rippleV, m.rippleP_pct);
    end
end
fclose(fid);
fprintf('Saved: %s\n', fullfile(outDir, 'comparison_results.csv'));

if ~cfg.makePlots, return; end

% ---------------- Figure 2: time behaviour from 0.5*Voc -------------------
sel = find(abs(cfg.startFractions - 0.5) < 1e-9, 1);
if isempty(sel), sel = 1; end
idx = [2 5 7];                                  % P&O 2 V, INC 2 V, Adaptive
col = {'b', [0 0.6 0], 'r'};
f2 = figure('Name', 'MPPT time response', 'Visible', cfg.plotVisible, 'Position', [50 50 1300 800]);
subplot(2, 2, 1); hold on; grid on;
for k = 1:3
    plot(out.res{idx(k), sel}.vref, 'Color', col{k}, 'LineWidth', 1.3);
end
plot([1 cfg.sim.nSamples], [pv.Vmpp pv.Vmpp], 'k--');
xlabel('Sample'); ylabel('Vref (V)'); title(sprintf('Voltage reference, start %.0f V', starts(sel)));
legend(out.names{idx(1)}, out.names{idx(2)}, out.names{idx(3)}, 'Vmpp', 'Location', 'southeast');

subplot(2, 2, 2); hold on; grid on;
for k = 1:3
    plot(100 * out.res{idx(k), sel}.p / pv.Pmpp, 'Color', col{k}, 'LineWidth', 1.3);
end
xlabel('Sample'); ylabel('Power (% of Pmpp)'); title('Extracted power');
ylim([90 100.5]);

subplot(2, 2, 3); hold on; grid on;
n = cfg.sim.nSamples;  z = (n - 59):n;
for k = 1:3
    plot(z, out.res{idx(k), sel}.v(z), 'Color', col{k}, 'LineWidth', 1.3);
end
plot([z(1) z(end)], [pv.Vmpp pv.Vmpp], 'k--');
xlabel('Sample'); ylabel('PV voltage (V)'); title('Steady-state oscillation (last 60 samples)');

subplot(2, 2, 4); hold on; grid on;
plot(pv.V, pv.P, 'Color', [0.6 0.6 0.6], 'LineWidth', 1.5);
for s = [1 nS]
    r = out.res{7, s};
    plot(r.v, r.p, '.-', 'Color', 'r', 'MarkerSize', 6);
end
plot(pv.Vmpp, pv.Pmpp, 'bo', 'MarkerFaceColor', 'b');
xlabel('Voltage (V)'); ylabel('Power (W)'); title('Adaptive INC path on the P-V curve');
print(f2, fullfile(outDir, 'fig2_time_response.png'), '-dpng', '-r130');

% ---------------- Figure 3: bar summary -----------------------------------
f3 = figure('Name', 'MPPT summary', 'Visible', cfg.plotVisible, 'Position', [50 50 1300 420]);
subplot(1, 3, 1); bar(T(:, 1)); grid on; ylim([min(T(:, 1)) - 1, 100]);
set(gca, 'XTick', 1:nC, 'XTickLabel', out.names, 'XTickLabelRotation', 45);
ylabel('Mean tracking efficiency (%)'); title('Efficiency over the whole run');
subplot(1, 3, 2); bar(T(:, 3)); grid on;
set(gca, 'XTick', 1:nC, 'XTickLabel', out.names, 'XTickLabelRotation', 45);
ylabel('Samples'); title('Worst-case settling to 1 %');
subplot(1, 3, 3); bar(T(:, 6)); grid on;
set(gca, 'XTick', 1:nC, 'XTickLabel', out.names, 'XTickLabelRotation', 45);
ylabel('Volts peak-to-peak'); title('Steady-state voltage ripple');
print(f3, fullfile(outDir, 'fig3_summary.png'), '-dpng', '-r130');
fprintf('Saved figures 2 and 3 in %s\n', outDir);
end

function y = nan_max(x)
if any(isnan(x)), y = NaN; else, y = max(x); end
end
