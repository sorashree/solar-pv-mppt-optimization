function [vref, st] = mppt_aincv_legacy(v, i, st, cc)
%LEGACY COPY of the original, kept only for equivalence and timing comparison.  Adaptive variable-step Incremental Conductance. Output: voltage reference [V].
%   Same decision rule as mppt_inc, but the step follows the slope:
%       dP/dV = V * e,   step = clamp( N * |dP/dV|, dVmin, dVmax )
%   Far from the MPP the slope is large, so the step is large (fast).
%   Close to the MPP the slope goes to zero, so the step shrinks (small ripple).
%   cc fields: Vinit Vmin Vmax dVinit N dVmin dVmax eps_inc dVtol dItol

if st.k == 0
    st.vref = clamp_v(cc.Vinit, cc);
elseif st.k == 1
    st.vref = clamp_v(st.vref + cc.dVinit, cc);
else
    dV = v - st.vprev;
    dI = i - st.iprev;
    move = 0;
    if abs(dV) < cc.dVtol
        if abs(dI) >= cc.dItol
            move = sign(dI) * cc.dVmin;   % current changed at fixed V
        end
    else
        e = dI / dV + i / max(v, 1e-6);
        if abs(e) > cc.eps_inc
            stepV = cc.N * abs(v * e);
            stepV = min(max(stepV, cc.dVmin), cc.dVmax);
            move  = sign(e) * stepV;
        end
    end
    st.vref = clamp_v(st.vref + move, cc);
end
st.k     = st.k + 1;
st.vprev = v;  st.iprev = i;  st.pprev = v * i;
vref = st.vref;
end

function y = clamp_v(x, cc)
y = min(max(x, cc.Vmin), cc.Vmax);
end
