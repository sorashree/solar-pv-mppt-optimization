function [vref, st] = mppt_inc_legacy(v, i, st, cc)
%LEGACY COPY of the original, kept only for equivalence and timing comparison.  Fixed-step Incremental Conductance. Output: voltage reference [V].
%   Uses dP/dV = I + V*dI/dV, so  e = dI/dV + I/V
%       e > 0  -> left of MPP  -> raise voltage
%       e < 0  -> right of MPP -> lower voltage
%       |e| <= eps_inc -> at MPP, hold
%   cc fields: Vinit Vmin Vmax dVinit dV eps_inc dVtol dItol

if st.k == 0
    st.vref = clamp_v(cc.Vinit, cc);
elseif st.k == 1
    st.vref = clamp_v(st.vref + cc.dVinit, cc);
else
    dV = v - st.vprev;
    dI = i - st.iprev;
    if abs(dV) < cc.dVtol
        if abs(dI) < cc.dItol
            move = 0;                     % nothing changed, hold
        else
            move = sign(dI);              % current changed at fixed V
        end
    else
        e = dI / dV + i / max(v, 1e-6);
        if abs(e) <= cc.eps_inc
            move = 0;                     % at MPP
        else
            move = sign(e);
        end
    end
    st.vref = clamp_v(st.vref + move * cc.dV, cc);
end
st.k     = st.k + 1;
st.vprev = v;  st.iprev = i;  st.pprev = v * i;
vref = st.vref;
end

function y = clamp_v(x, cc)
y = min(max(x, cc.Vmin), cc.Vmax);
end
