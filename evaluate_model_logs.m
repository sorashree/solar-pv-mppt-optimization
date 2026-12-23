function m = evaluate_model_logs(t, v, i, Pmpp, opts)
%EVALUATE_MODEL_LOGS  Score logged waveforms from the faculty model (use this on the real model).
%   m = evaluate_model_logs(t, v, i, Pmpp)
%   t [s], v [V], i [A]: column vectors logged from the PV terminals (To Workspace, Array format).
%   Pmpp [W]: maximum power of the faculty PV model at the test condition.
%             Under uniform irradiance with the supplied curve, Pmpp = 16670.5977 W
%             ONLY IF the model reproduces the Excel curve. Check that first.
%   opts (optional struct): tol (default 0.02), ssTime (default last 20 % of the run, in s),
%                           makePlot (default true)
%
%   Outputs: eta_total (%), settle_time (s, power stays within tol of Pmpp), eta_ss (%),
%            rippleV, rippleP (peak-to-peak in the steady-state window).
%   Remove start-up transients of the converter before judging, or set opts.t0.

if nargin < 5, opts = struct(); end
if ~isfield(opts, 'tol'),      opts.tol = 0.02;      end
if ~isfield(opts, 'makePlot'), opts.makePlot = true; end
if ~isfield(opts, 't0'),       opts.t0 = t(1);       end

t = t(:);  v = v(:);  i = i(:);
keep = t >= opts.t0;
t = t(keep);  v = v(keep);  i = i(keep);
p = v .* i;
T = t(end) - t(1);
if ~isfield(opts, 'ssTime'), opts.ssTime = 0.2 * T; end

m.eta_total = 100 * trapz(t, p) / (Pmpp * T);
below = find(p < (1 - opts.tol) * Pmpp, 1, 'last');
if isempty(below)
    m.settle_time = 0;
elseif below >= numel(p)
    m.settle_time = NaN;               % never settled
else
    m.settle_time = t(below) - t(1);
end
ss = t >= t(end) - opts.ssTime;
m.eta_ss  = 100 * mean(p(ss)) / Pmpp;
m.rippleV = max(v(ss)) - min(v(ss));
m.rippleP = max(p(ss)) - min(p(ss));

fprintf('Tracking efficiency (whole log) : %.3f %%\n', m.eta_total);
fprintf('Time to stay within %.1f %% of Pmpp : %.4g s\n', 100 * opts.tol, m.settle_time);
fprintf('Steady-state efficiency         : %.3f %%\n', m.eta_ss);
fprintf('Steady-state ripple             : %.3f V, %.2f W peak-to-peak\n', m.rippleV, m.rippleP);

if opts.makePlot
    figure('Name', 'Model logs');
    subplot(3, 1, 1); plot(t, p, 'r'); hold on; grid on;
    plot([t(1) t(end)], [Pmpp Pmpp], 'k--'); ylabel('P (W)'); title('PV power vs Pmpp');
    subplot(3, 1, 2); plot(t, v, 'b'); grid on; ylabel('V (V)');
    subplot(3, 1, 3); plot(t, i, 'm'); grid on; ylabel('I (A)'); xlabel('Time (s)');
end
end
