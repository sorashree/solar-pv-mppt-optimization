function [vref, st] = mppt_po(v, i, st, cc)
%MPPT_PO  Fixed-step Perturb and Observe. Output: voltage reference [V].
%   Inputs : v, i  measured PV voltage [V] and current [A]
%            st    controller memory (start with mppt_init_state)
%            cc    settings: Vinit Vmin Vmax dVinit dV
%   Rule   : power went up -> keep direction, power went down -> reverse.
%   Speed  : clamp, min and max are inlined as plain comparisons (no local-function
%            call, no builtin call per sample). Output is bit-identical to
%            mppt_po_legacy (checked in selftest_round1).
%#codegen

k = st.k;
p = v * i;
if k == 0                          % first call: jump to the starting reference
    vr = cc.Vinit;
elseif k == 1                      % second call: small kick to get a power change
    st.dir = 1;
    vr = st.vref + cc.dVinit;
else
    if p < st.pprev
        st.dir = -st.dir;          % moved the wrong way
    end
    vr = st.vref + st.dir * cc.dV;
end
if vr < cc.Vmin                    % clamp to [Vmin, Vmax]
    vr = cc.Vmin;
elseif vr > cc.Vmax
    vr = cc.Vmax;
end
st.k     = k + 1;
st.vref  = vr;
st.pprev = p;
vref = vr;
end
