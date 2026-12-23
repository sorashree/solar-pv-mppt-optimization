function D = mppt_block_duty(v, i, Dinit, Dmin, Dmax, dVdD, N, dVmin, dVmax, eps_inc, dVinit)
%MPPT_BLOCK_DUTY  Simulink MATLAB Function block wrapper. Output: duty cycle D.
%   Runs the same adaptive INC in "voltage-equivalent" units and converts each
%   voltage move to a duty move:   dD = dV / dVdD
%   dVdD = change in PV voltage per unit change in duty.
%       Ideal boost with the PV on the input side: dVdD = -Vdc  (duty up -> PV voltage down)
%   dVdD is CONVERTER DEPENDENT. It is unknown until the faculty gives the model.
%   A larger |dVdD| gives smaller duty steps. If the duty moves too much per sample,
%   increase |dVdD| or lower N, dVmax. Tune on the faculty model.
%   dVmin, dVmax, dVinit are in volt-equivalents, so duty step = volts / |dVdD|.
%
%   Block inputs : v [V], i [A]   (CONNECT TO FACULTY MODEL)
%   Block output : D (clamped to [Dmin, Dmax])
%   Anti-windup  : if D is clamped, the internal voltage-equivalent is pulled back.
%
%   NOT yet run inside Simulink. Algebra checked in selftest_round1.m only.
%#codegen

persistent st cc Dcmd
if isempty(st)
    % Internal coordinates: Vint is a voltage-equivalent that starts at 0.
    % The clamp is wide open here because D is limited directly below.
    cc = struct('Vinit', 0, 'Vmin', -1e9, 'Vmax', 1e9, 'dVinit', dVinit, ...
                'N', N, 'dVmin', dVmin, 'dVmax', dVmax, 'eps_inc', eps_inc, ...
                'dVtol', 1e-6, 'dItol', 1e-6);
    st = mppt_init_state();
    Dcmd = Dinit;
end
[vint, st] = mppt_aincv(v, i, st, cc);
Dnew = Dinit + vint / dVdD;
Dcmd = min(max(Dnew, Dmin), Dmax);
if Dcmd ~= Dnew                       % anti-windup
    st.vref = (Dcmd - Dinit) * dVdD;
end
D = Dcmd;
end
