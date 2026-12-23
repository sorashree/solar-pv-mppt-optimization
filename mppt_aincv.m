function [vref, st] = mppt_aincv(v, i, st, cc)
%MPPT_AINCV  Adaptive variable-step Incremental Conductance. Output: voltage reference [V].
%   Same decision rule as mppt_inc, but the step follows the slope:
%       dP/dV = V * e,   step = clamp( N * |dP/dV|, dVmin, dVmax )
%   Far from the MPP the slope is large, so the step is large (fast).
%   Close to the MPP the slope goes to zero, so the step shrinks (small ripple).
%   cc fields: Vinit Vmin Vmax dVinit N dVmin dVmax eps_inc dVtol dItol
%   Speed  : sign/min/max/clamp inlined as comparisons; unused power product removed.
%            Output is bit-identical to mppt_aincv_legacy (checked in selftest_round1).
%#codegen

k = st.k;
if k == 0
    vr = cc.Vinit;
elseif k == 1
    vr = st.vref + cc.dVinit;
else
    vr = st.vref;
    dV = v - st.vprev;
    dI = i - st.iprev;
    if abs(dV) < cc.dVtol
        % voltage did not change: react to a current change only
        if dI >= cc.dItol
            vr = vr + cc.dVmin;
        elseif dI <= -cc.dItol
            vr = vr - cc.dVmin;
        end
    else
        if v > 1e-6, vd = v; else, vd = 1e-6; end
        e  = dI / dV + i / vd;
        ae = abs(e);
        if ae > cc.eps_inc
            s = cc.N * (abs(v) * ae);          % N * |dP/dV|
            if s < cc.dVmin
                s = cc.dVmin;
            end
            if s > cc.dVmax
                s = cc.dVmax;
            end
            if e > 0
                vr = vr + s;
            else
                vr = vr - s;
            end
        end
    end
end
if vr < cc.Vmin
    vr = cc.Vmin;
elseif vr > cc.Vmax
    vr = cc.Vmax;
end
st.k     = k + 1;
st.vref  = vr;
st.vprev = v;
st.iprev = i;
vref = vr;
end
