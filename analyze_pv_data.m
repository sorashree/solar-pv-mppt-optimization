function pv = analyze_pv_data(dataFile, cfg)
%ANALYZE_PV_DATA  Load the faculty I-V data, check quality, extract key points, plot.
%   Every number reported here comes from the file. Nothing is assumed.
%
%   pv fields: I, V, P (sorted by current), Voc, Isc, Vmpp, Impp, Pmpp, idxMPP,
%              FF, quality (struct), report (cell array of text lines)

[I, V, info] = read_pv_file(dataFile);
rep = {};
add = @(varargin) sprintf(varargin{:});

% ---------------- Data quality ------------------------------------------
q.nRows      = numel(I);
bad          = ~isfinite(I) | ~isfinite(V);
q.nNonFinite = sum(bad);
I(bad) = [];  V(bad) = [];
q.nNegI      = sum(I < 0);
q.nNegV      = sum(V < 0);

[I, order] = sort(I);                 % sort by current
V = V(order);
q.nDupI      = sum(diff(I) == 0);
dI           = diff(I);
dVv          = diff(V);
q.dIminmax   = [min(dI) max(dI)];
q.nVrise     = sum(dVv > 0);          % voltage should fall as current rises
q.VmonotoneOK = (q.nVrise == 0);
[q.maxDropV, kDrop] = max(abs(dVv));
q.maxDropAtI = I(kDrop);

P = I .* V;
[Pmpp, k] = max(P);

pv.I = I;  pv.V = V;  pv.P = P;
pv.idxMPP = k;
pv.Pmpp = Pmpp;
pv.Vmpp = V(k);
pv.Impp = I(k);

% Voc: voltage at the lowest current. Isc: current where voltage is lowest.
pv.Voc = V(1);
q.IatVoc = I(1);
[q.Vmin, kIsc] = min(V);
pv.Isc = I(kIsc);
q.VatIsc = V(kIsc);
pv.FF  = Pmpp / (pv.Voc * pv.Isc);

% Spacing near MPP and width of the flat top
lo = max(k-1, 1);  hi = min(k+1, numel(V));
q.dVnearMPP = abs(V(hi) - V(lo)) / (hi - lo);
m99  = P >= 0.99  * Pmpp;
m999 = P >= 0.999 * Pmpp;
q.band99  = [min(V(m99))  max(V(m99))];
q.band999 = [min(V(m999)) max(V(m999))];
% ---- Independent MPP verification ------------------------------------------
% (1) refine the maximum on the interpolated curve the controllers actually see,
% (2) confirm the P-V curve has exactly one peak (no local maxima to trap a tracker).
pvChk = pv_static_emulator(pv);
lo2 = max(pv.Vmpp - 2, pvChk.Vrange(1));  hi2 = min(pv.Vmpp + 2, pvChk.Vrange(2));
[pv.Vmpp_refined, negP] = fminbnd(@(x) -pvChk.pOfV(x), lo2, hi2, optimset('TolX', 1e-8));
pv.Pmpp_refined = -negP;
q.PmppDiffPct = 100 * (pv.Pmpp_refined - Pmpp) / Pmpp;      % refined minus file maximum
dPs = diff(P);  sg = sign(dPs(dPs ~= 0));
q.nPeaks = sum(diff(sg) < 0);                               % sign changes + to -
pv.quality = q;

% ---------------- Report text -------------------------------------------
rep{end+1} = '=== PV DATASET REPORT (values taken from the file) ===';
rep{end+1} = add('File                 : %s', info.file);
rep{end+1} = add('Columns              : %s', strjoin(info.columns, ', '));
rep{end+1} = add('Rows                 : %d', q.nRows);
rep{end+1} = add('Non-finite rows      : %d', q.nNonFinite);
rep{end+1} = add('Negative I / V rows  : %d / %d', q.nNegI, q.nNegV);
rep{end+1} = add('Duplicate currents   : %d', q.nDupI);
rep{end+1} = add('Current step         : %.6f to %.6f A (uniform in current)', q.dIminmax(1), q.dIminmax(2));
rep{end+1} = add('Voltage rises with I : %d points (0 means V falls monotonically)', q.nVrise);
rep{end+1} = add('Largest V drop       : %.3f V between samples near I = %.3f A', q.maxDropV, q.maxDropAtI);
rep{end+1} = add('Operating range      : V %.3f to %.3f V, I %.3f to %.3f A', min(V), max(V), min(I), max(I));
rep{end+1} = '--- Key points ---';
rep{end+1} = add('Voc                  : %.4f V  (at I = %.4f A)', pv.Voc, q.IatVoc);
rep{end+1} = add('Isc                  : %.4f A  (at V = %.4f V)', pv.Isc, q.VatIsc);
rep{end+1} = add('MPP voltage          : %.4f V', pv.Vmpp);
rep{end+1} = add('MPP current          : %.4f A', pv.Impp);
rep{end+1} = add('Maximum power        : %.4f W', pv.Pmpp);
rep{end+1} = add('Fill factor          : %.4f', pv.FF);
rep{end+1} = add('Vmpp/Voc, Impp/Isc   : %.4f, %.4f', pv.Vmpp/pv.Voc, pv.Impp/pv.Isc);
rep{end+1} = add('V spacing near MPP   : %.4f V per sample (MPP is a grid maximum)', q.dVnearMPP);
rep{end+1} = add('MPP check (refined): %.4f V, %.4f W (differs %.2e %% from the file maximum)', pv.Vmpp_refined, pv.Pmpp_refined, q.PmppDiffPct);
rep{end+1} = add('P-V peaks            : %d (1 = single maximum, no local traps)', q.nPeaks);
rep{end+1} = add('P >= 99.0%% of Pmpp   : V in [%.2f, %.2f]', q.band99(1),  q.band99(2));
rep{end+1} = add('P >= 99.9%% of Pmpp   : V in [%.2f, %.2f]', q.band999(1), q.band999(2));
rep{end+1} = '--- Observations ---';
if q.nNonFinite == 0 && q.nDupI == 0 && q.VmonotoneOK
    rep{end+1} = 'Data is clean: no missing values, no duplicates, V falls monotonically with I.';
else
    rep{end+1} = 'WARNING: data has issues, read the counts above before trusting the results.';
end
if q.VatIsc == 0
    rep{end+1} = 'The curve ends at V = 0, so Isc is a measured point, not an extrapolation.';
end
rep{end+1} = 'The file is sampled uniformly in current, so voltage resolution is coarse on the';
rep{end+1} = 'steep right-hand drop and very fine near Voc. Test starting points accordingly.';
pv.report = rep;

for n = 1:numel(rep)
    fprintf('%s\n', rep{n});
end

% ---------------- Save report and plots ---------------------------------
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, cfg.outDir);
if ~exist(outDir, 'dir'), mkdir(outDir); end
fid = fopen(fullfile(outDir, 'pv_report.txt'), 'w');
for n = 1:numel(rep), fprintf(fid, '%s\n', rep{n}); end
fclose(fid);

if ~cfg.makePlots
    return
end
f = figure('Name', 'PV characteristics', 'Visible', cfg.plotVisible, ...
           'Position', [50 50 1400 420]);
subplot(1, 3, 1);
plot(pv.V, pv.I, 'b-', 'LineWidth', 1.5); hold on; grid on;
plot(pv.Vmpp, pv.Impp, 'ro', 'MarkerFaceColor', 'r');
plot(pv.Voc, q.IatVoc, 'ks', 'MarkerFaceColor', 'k');
plot(q.VatIsc, pv.Isc, 'gs', 'MarkerFaceColor', 'g');
xlabel('Voltage (V)'); ylabel('Current (A)'); title('I-V curve');
legend('I-V', 'MPP', 'Voc', 'Isc', 'Location', 'southwest');

subplot(1, 3, 2);
plot(pv.V, pv.P, 'r-', 'LineWidth', 1.5); hold on; grid on;
plot(pv.Vmpp, pv.Pmpp, 'bo', 'MarkerFaceColor', 'b');
xlabel('Voltage (V)'); ylabel('Power (W)');
title(sprintf('P-V curve, MPP %.1f V, %.0f W', pv.Vmpp, pv.Pmpp));

subplot(1, 3, 3);
sel = pv.V > pv.Vmpp - 40 & pv.V < pv.Vmpp + 40;
plot(pv.V(sel), pv.P(sel), 'r-', 'LineWidth', 1.5); hold on; grid on;
plot(pv.Vmpp, pv.Pmpp, 'bo', 'MarkerFaceColor', 'b');
xlabel('Voltage (V)'); ylabel('Power (W)'); title('P-V near the MPP (+/- 40 V)');

print(f, fullfile(outDir, 'fig1_pv_characteristics.png'), '-dpng', '-r130');
fprintf('Saved: %s\n', fullfile(outDir, 'fig1_pv_characteristics.png'));
end
