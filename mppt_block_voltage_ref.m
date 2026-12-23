function vref = mppt_block_voltage_ref(v, i, Vinit, Vmin, Vmax, dVinit, N, dVmin, dVmax, eps_inc)
%MPPT_BLOCK_VOLTAGE_REF  Simulink MATLAB Function block wrapper. Output: Vref [V].
%   Paste the body into a MATLAB Function block, or keep this file on the path and
%   call it from the block. Run the block at the MPPT sample time (set a discrete
%   sample time on the block or put it in a triggered/enabled subsystem).
%
%   Block inputs  : v  = PV voltage [V],  i = PV current [A]   (CONNECT TO FACULTY MODEL)
%   Block params  : set as Parameter data in the block (names below)
%   Block output  : vref [V]  -> feed the voltage control loop (CONNECT / DESIGN LATER)
%
%   NOT yet run inside Simulink. The logic is the same mppt_aincv.m used in the tests.
%#codegen

persistent st cc
if isempty(st)
    cc = struct('Vinit', Vinit, 'Vmin', Vmin, 'Vmax', Vmax, 'dVinit', dVinit, ...
                'N', N, 'dVmin', dVmin, 'dVmax', dVmax, 'eps_inc', eps_inc, ...
                'dVtol', 1e-6, 'dItol', 1e-6);
    st = mppt_init_state();
end
[vref, st] = mppt_aincv(v, i, st, cc);
end
