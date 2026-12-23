function make_report_figures(pv, cfg, cmp, tm)
%MAKE_REPORT_FIGURES  The five presentation figures (all from measured/computed data).
%   fig4_pv_curve_mpp.png         P-V curve with the MPP marked
%   fig5_iv_curve_mpp.png         I-V curve with the MPP marked
%   fig6_tracking_convergence.png Vref and |V - Vmpp| versus iteration
%   fig7_power_vs_iteration.png   power versus iteration (full and zoom)
%   fig8_compute_time.png         controller computation time (needs tm from benchmark_timing)
%   Controllers shown: P&O 2 V, INC 2 V and Adaptive INC (same three as fig2), start 0.5*Voc.

here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, cfg.outDir);
if ~exist(outDir, 'dir'), mkdir(outDir); end

sel = find(abs(cfg.startFractions - 0.5) < 1e-9, 1);
if isempty(sel), sel = 1; end
vstart = cfg.startFractions(sel) * pv.Voc;
idx   = [2 5 7];                                  % rows of cmp: P&O 2 V, INC 2 V, Adaptive INC
nm    = {'P&O (2 V step)', 'INC (2 V step)', 'Adaptive INC'};
col   = {[0.00 0.45 0.74], [0.00 0.60 0.20], [0.85 0.10 0.10]};
sty   = {'-', '--', '-'};
lw    = [1.6 1.6 2.2];
Pn    = cfg.sim.nSamples;

% ------------------------------------------------------------------ fig 4: P-V
f = new_fig(cfg, [60 60 1250 520]);
subplot(1, 2, 1); hold on; grid on; box on;
plot(pv.V, pv.P, '-', 'Color', col{3}, 'LineWidth', 2);
plot(pv.Vmpp, pv.Pmpp, 'ko', 'MarkerFaceColor', [1 0.85 0], 'MarkerSize', 10, 'LineWidth', 1.2);
plot([pv.Vmpp pv.Vmpp], [0 pv.Pmpp], 'k:', 'LineWidth', 1);
text(pv.Vmpp - 8, pv.Pmpp * 0.55, sprintf('MPP\nV = %.2f V\nI = %.2f A\nP = %.1f W', pv.Vmpp, pv.Impp, pv.Pmpp), ...
     'HorizontalAlignment', 'right', 'FontSize', 11, 'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);
xlabel('PV voltage, V (V)'); ylabel('PV power, P (W)');
title('P-V characteristic with maximum power point');
legend('P-V curve', 'MPP', 'V_{mpp}', 'Location', 'northwest');
xlim([0 pv.Voc * 1.02]); ylim([0 pv.Pmpp * 1.1]);
subplot(1, 2, 2); hold on; grid on; box on;
z = pv.V > pv.Vmpp - 40 & pv.V < pv.Vmpp + 40;
plot(pv.V(z), pv.P(z), '-', 'Color', col{3}, 'LineWidth', 2);
plot(pv.Vmpp, pv.Pmpp, 'ko', 'MarkerFaceColor', [1 0.85 0], 'MarkerSize', 10, 'LineWidth', 1.2);
xlabel('PV voltage, V (V)'); ylabel('PV power, P (W)');
title('Zoom: V_{mpp} \pm 40 V');
legend('P-V curve', 'MPP', 'Location', 'south');
save_fig(f, fullfile(outDir, 'fig4_pv_curve_mpp.png'));

% ------------------------------------------------------------------ fig 5: I-V
f = new_fig(cfg, [60 60 700 520]);
hold on; grid on; box on;
plot(pv.V, pv.I, '-', 'Color', col{1}, 'LineWidth', 2);
plot(pv.Vmpp, pv.Impp, 'ko', 'MarkerFaceColor', [1 0.85 0], 'MarkerSize', 10, 'LineWidth', 1.2);
plot(pv.Voc, pv.quality.IatVoc, 'ks', 'MarkerFaceColor', 'k', 'MarkerSize', 7);
plot(pv.quality.VatIsc, pv.Isc, 'ks', 'MarkerFaceColor', [0.5 0.5 0.5], 'MarkerSize', 7);
text(pv.Vmpp - 10, pv.Impp * 0.55, sprintf('MPP\nV = %.2f V\nI = %.2f A', pv.Vmpp, pv.Impp), ...
     'HorizontalAlignment', 'right', 'FontSize', 11, 'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);
xlabel('PV voltage, V (V)'); ylabel('PV current, I (A)');
title('I-V characteristic with maximum power point');
legend('I-V curve', 'MPP', sprintf('V_{oc} = %.1f V', pv.Voc), sprintf('I_{sc} = %.1f A', pv.Isc), 'Location', 'southwest');
xlim([0 pv.Voc * 1.02]); ylim([0 pv.Isc * 1.1]);
save_fig(f, fullfile(outDir, 'fig5_iv_curve_mpp.png'));

% ------------------------------------------------------------------ fig 6: convergence
f = new_fig(cfg, [60 60 1300 520]);
nShow = 160;                                       % enough to show every controller settling
k = 1:nShow;
subplot(1, 2, 1); hold on; grid on; box on;
for c = 1:3
    r = cmp.res{idx(c), sel};
    plot(k, r.vref(k), sty{c}, 'Color', col{c}, 'LineWidth', lw(c));
end
plot([1 nShow], [pv.Vmpp pv.Vmpp], 'k:', 'LineWidth', 1.3);
xlabel('Iteration, k (samples)'); ylabel('Voltage reference, V_{ref} (V)');
title(sprintf('Tracking convergence of V_{ref} (start %.0f V)', vstart));
legend(nm{1}, nm{2}, nm{3}, sprintf('V_{mpp} = %.2f V', pv.Vmpp), 'Location', 'southeast');
subplot(1, 2, 2); hold on; grid on; box on;
for c = 1:3
    r = cmp.res{idx(c), sel};
    plot(k, max(abs(r.v(k) - pv.Vmpp), 1e-3), sty{c}, 'Color', col{c}, 'LineWidth', lw(c));
end
set(gca, 'YScale', 'log');
xlabel('Iteration, k (samples)'); ylabel('Voltage error, |V - V_{mpp}| (V)');
title('Distance from V_{mpp} (floored at 1 mV)');
legend(nm{1}, nm{2}, nm{3}, 'Location', 'northeast');
save_fig(f, fullfile(outDir, 'fig6_tracking_convergence.png'));

% ------------------------------------------------------------------ fig 7: power vs iteration
f = new_fig(cfg, [60 60 1300 520]);
subplot(1, 2, 1); hold on; grid on; box on;
for c = 1:3
    r = cmp.res{idx(c), sel};
    plot(1:Pn, r.p / 1000, sty{c}, 'Color', col{c}, 'LineWidth', lw(c));
end
plot([1 Pn], [pv.Pmpp pv.Pmpp] / 1000, 'k:', 'LineWidth', 1.3);
xlabel('Iteration, k (samples)'); ylabel('Extracted power, P (kW)');
title(sprintf('Power versus iteration (start %.0f V)', vstart));
legend(nm{1}, nm{2}, nm{3}, sprintf('P_{mpp} = %.3f kW', pv.Pmpp / 1000), 'Location', 'southeast');
subplot(1, 2, 2); hold on; grid on; box on;
for c = 1:3
    r = cmp.res{idx(c), sel};
    plot(1:Pn, 100 * r.p / pv.Pmpp, sty{c}, 'Color', col{c}, 'LineWidth', lw(c));
end
plot([1 Pn], [99 99], 'k:', 'LineWidth', 1);
xlabel('Iteration, k (samples)'); ylabel('Power, % of P_{mpp} (%)');
title('Zoom: 95 % to 100 % of P_{mpp}');
ylim([95 100.2]); xlim([1 300]);
legend(nm{1}, nm{2}, nm{3}, '99 % of P_{mpp}', 'Location', 'southeast');
save_fig(f, fullfile(outDir, 'fig7_power_vs_iteration.png'));

% ------------------------------------------------------------------ fig 8: compute time
if nargin >= 4 && ~isempty(tm) && all(tm.verified)
    f = new_fig(cfg, [60 60 1350 540]);
    M  = reshape(tm.median, 3, 3).';                 % rows: P&O, INC, AdaptiveINC; cols: orig, optimized, fast
    Lo = M - reshape(tm.q25, 3, 3).';
    Hi = reshape(tm.q75, 3, 3).' - M;
    subplot(1, 2, 1); hold on; grid on; box on;
    hb = bar(M, 0.8);
    set(hb(1), 'FaceColor', [0.75 0.75 0.75]);
    set(hb(2), 'FaceColor', [0.55 0.65 0.85]);
    set(hb(3), 'FaceColor', [0.95 0.55 0.25]);
    set(gca, 'XTick', 1:3, 'XTickLabel', {'P&O', 'INC', 'Adaptive INC'});
    ylabel('Time per controller call (\mus)');
    title(sprintf('Computation time by code version (median of %d repetitions)', tm.nReps));
    legend('Original', 'Optimized (struct)', 'Fast (scalar state)', 'Location', 'northwest');
    plot([0.5 3.5], [tm.floor tm.floor], 'r--', 'LineWidth', 1.2);
    text(3.45, tm.floor, 'harness floor', 'Color', 'r', 'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', 'FontSize', 9);
    xlim([0.5 3.5]);
    subplot(1, 2, 2); hold on; grid on; box on;
    [ms, ord] = sort(tm.median, 'descend');
    barh(1:numel(ms), ms, 0.7, 'FaceColor', [0.55 0.65 0.85]);
    for j = 1:numel(ord)
        plot([tm.q25(ord(j)) tm.q75(ord(j))], [j j], 'k-', 'LineWidth', 1.6);
    end
    set(gca, 'YTick', 1:numel(ms), 'YTickLabel', tm.names(ord));
    xlabel('Time per controller call (\mus), bar = median, line = 25-75 % range');
    title('Ranking of all variants (fastest at the top)');
    save_fig(f, fullfile(outDir, 'fig8_compute_time.png'));
else
    fprintf('fig8 skipped: no verified timing data (run benchmark_timing first).\n');
end
fprintf('Saved report figures 4-8 in %s\n', outDir);
end

function f = new_fig(cfg, pos)
f = figure('Visible', cfg.plotVisible, 'Position', pos, 'Color', 'w');
set(f, 'DefaultAxesFontSize', 11, 'DefaultTextFontSize', 11);
end

function save_fig(f, file)
print(f, file, '-dpng', '-r200');
if strcmp(get(f, 'Visible'), 'off'), close(f); end
end
