function [vref, st] = mppt_inc(v, i, st, cc)
%MPPT_INC  Fixed-step Incremental Conductance. Output: voltage reference [V].
%   Uses dP/dV = I + V*dI/dV, so  e = dI/dV + I/V
%       e > 0  -> left of MPP  -> raise voltage
%       e < 0  -> right of MPP -> lower voltage
%       |e| <= eps_inc -> at MPP, hold
%   cc fields: Vinit Vmin Vmax dVinit dV eps_inc dVtol dItol
%   Speed  : sign/min/max/clamp inlined as comparisons; unused power product removed.
%            Output is bit-identical to mppt_inc_legacy (checked in selftest_round1).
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
        % voltage did not change: react to a current change only (irradiance step)
        if dI >= cc.dItol
            vr = vr + cc.dV;
        elseif dI <= -cc.dItol
            vr = vr - cc.dV;
        end
    else
        if v > 1e-6, vd = v; else, vd = 1e-6; end
        e = dI / dV + i / vd;
        if e > cc.eps_inc
            vr = vr + cc.dV;
        elseif e < -cc.eps_inc
            vr = vr - cc.dV;
        end                        % |e| <= eps_inc: at MPP, hold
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
