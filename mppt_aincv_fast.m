function vref = mppt_aincv_fast(v, i, cc)
%MPPT_AINCV_FAST  Same adaptive INC as mppt_aincv, with scalar persistent state.
%   Bit-identical to mppt_aincv_legacy (checked in selftest_round1).
%   Reset with  mppt_aincv_fast()  (no arguments).  Usage: vref = mppt_aincv_fast(v, i, cc)
%   cc fields: Vinit Vmin Vmax dVinit N dVmin dVmax eps_inc dVtol dItol
%#codegen
persistent k vr0 vp ip
if nargin == 0                       % reset
    k = 0;  vr0 = 0;  vp = 0;  ip = 0;  vref = NaN;
    return
end
if isempty(k), k = 0;  vr0 = 0;  vp = 0;  ip = 0; end
if k == 0
    vr = cc.Vinit;
elseif k == 1
    vr = vr0 + cc.dVinit;
else
    vr = vr0;
    dV = v - vp;
    dI = i - ip;
    if abs(dV) < cc.dVtol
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
            s = cc.N * (abs(v) * ae);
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
k = k + 1;  vr0 = vr;  vp = v;  ip = i;
vref = vr;
end
