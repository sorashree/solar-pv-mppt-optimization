function m = evaluate_performance(res, pv, simcfg, Ts)
%EVALUATE_PERFORMANCE  Metrics for one static-curve run.
%   Valid on the static emulator: tracking efficiency, MPP error, settling time
%   (in samples) and steady-state ripple. Convert samples to seconds only if
%   Ts (MPPT sample time) is known; otherwise seconds stay NaN.

p = res.p;  v = res.v;
n = numel(p);
w = min(simcfg.ssWindow, n);
ss = (n - w + 1):n;

m.eta_total = 100 * sum(p) / (n * pv.Pmpp);          % energy-style efficiency over whole run
m.eta_ss    = 100 * mean(p(ss)) / pv.Pmpp;           % efficiency once settled
m.Vss_err   = mean(v(ss)) - pv.Vmpp;                 % [V]
m.Pss_err   = 100 * (pv.Pmpp - mean(p(ss))) / pv.Pmpp;   % [% of Pmpp]
m.rippleV   = max(v(ss)) - min(v(ss));               % peak-to-peak [V]
m.rippleP   = max(p(ss)) - min(p(ss));               % peak-to-peak [W]
m.rippleP_pct = 100 * m.rippleP / pv.Pmpp;

m.settle1   = settle_samples(p, 0.99,  pv.Pmpp);     % samples to stay within 1 %
m.settle01  = settle_samples(p, 0.999, pv.Pmpp);     % samples to stay within 0.1 %
if isnan(Ts)
    m.settle1_s  = NaN;
    m.settle01_s = NaN;
else
    m.settle1_s  = m.settle1  * Ts;
    m.settle01_s = m.settle01 * Ts;
end
end

function s = settle_samples(p, frac, Pmpp)
% First sample after which power never drops below frac*Pmpp again.
below = find(p < frac * Pmpp, 1, 'last');
if isempty(below)
    s = 0;
elseif below >= numel(p)
    s = NaN;                  % never settled inside the run
else
    s = below;                % samples spent outside the band
end
end
