function cfg = config_round1(pv, preset)
%CONFIG_ROUND1  Every tunable setting in one place.
%   cfg = config_round1()              -> static settings only
%   cfg = config_round1(pv)            -> also fills limits derived from the dataset
%   cfg = config_round1(pv, 'noisy')   -> adaptive-INC preset for ripple / noisy v and i
%   Presets: 'clean' (default) for filtered or noise-free v and i,
%            'noisy' when the measured v and i carry switching ripple or sensor noise.
%
%   Sections marked FACULTY-DEPENDENT must be set once the real model,
%   converter and sample time are known. Nothing there is invented.

if nargin < 2 || isempty(preset), preset = 'clean'; end
cfg.preset = preset;

% ---------------- FACULTY-DEPENDENT (unknown for now) -------------------
cfg.Ts_mppt    = NaN;            % [s] MPPT sample time. NaN = unknown, results stay in samples.
cfg.outputType = 'voltage_ref';  % 'voltage_ref' (default) or 'duty'
cfg.dVdD       = NaN;            % [V per unit duty] needed only for duty output.
                                 % Ideal boost, PV on the input side: dVdD = -Vdc.

% ---------------- Simulation / test settings (static data only) ---------
cfg.sim.nSamples   = 800;        % controller iterations per run
cfg.sim.alpha      = 1;          % 1 = PV voltage reaches Vref every sample (ideal inner loop)
cfg.sim.noise_pct  = 0;          % measurement noise, percent of reading (0 = none)
cfg.sim.ssWindow   = 100;        % last N samples used for steady-state metrics
cfg.startFractions = [0.30 0.50 0.80 0.90 0.97];   % start voltages as a fraction of Voc
cfg.noiseTestPct   = 0.1;        % ASSUMED noise for the optional stress test (not a sensor spec)

% ---------------- Output / plotting -------------------------------------
cfg.makePlots   = true;          % false = numbers only, no figures
cfg.plotVisible = 'on';          % 'off' = draw and save figures without opening windows
cfg.outDir      = 'results';     % folder for figures and tables

% ---------------- Controller settings (voltage reference output) -------
% Fixed-step baselines
cfg.ctrl.dV       = 2.0;         % [V] fixed step for P&O and INC baselines
cfg.ctrl.eps_inc  = 1e-3;        % [A/V] INC dead band on dI/dV + I/V
cfg.ctrl.dVtol    = 1e-6;        % [V] |dV| below this counts as "no voltage change"
cfg.ctrl.dItol    = 1e-6;        % [A] |dI| below this counts as "no current change"
% Adaptive variable-step INC (gain chosen with tune_aincv.m, one notch below its optimum)
cfg.ctrl.N        = 0.20;        % step gain: step = N * |dP/dV|   [V per (W/V)]
cfg.ctrl.dVmax    = 10.0;        % [V] largest step
cfg.ctrl.dVinit   = 1.0;         % [V] first perturbation
switch lower(preset)
    case 'clean'
        cfg.ctrl.dVmin = 0.05;   % [V] smallest step (noise-free or well filtered v, i)
    case 'noisy'
        cfg.ctrl.dVmin = 2.0;    % [V] larger floor so noise cannot flip the decision
        cfg.ctrl.dVmax = 5.0;    % [V] smaller cap so a noise spike cannot throw the voltage far
    otherwise
        error('config_round1:preset', 'Unknown preset "%s". Use clean or noisy.', preset);
end

% ---------------- Limits derived from the dataset -----------------------
if nargin > 0 && ~isempty(pv)
    cfg.ctrl.Vmin  = 0.30 * pv.Voc;   % engineering choice, replace with converter limit
    cfg.ctrl.Vmax  = 0.98 * pv.Voc;   % engineering choice, replace with converter limit
    cfg.ctrl.Vinit = 0.80 * pv.Voc;   % starting reference (a common rule of thumb)
else
    cfg.ctrl.Vmin  = NaN;
    cfg.ctrl.Vmax  = NaN;
    cfg.ctrl.Vinit = NaN;
end
end
