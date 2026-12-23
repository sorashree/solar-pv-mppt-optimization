function [vref, st] = mppt_po_legacy(v, i, st, cc)
%LEGACY COPY of the original, kept only for equivalence and timing comparison.  Fixed-step Perturb and Observe. Output: voltage reference [V].
%   Inputs : v, i  measured PV voltage [V] and current [A]
%            st    controller memory (start with mppt_init_state)
%            cc    settings: Vinit Vmin Vmax dVinit dV
%   Rule   : power went up -> keep direction, power went down -> reverse.

p = v * i;
if st.k == 0                       % first call: jump to the starting reference
    st.vref = clamp_v(cc.Vinit, cc);
elseif st.k == 1                   % second call: store a reference sample, small kick
    st.dir  = 1;
    st.vref = clamp_v(st.vref + cc.dVinit, cc);
else
    if p < st.pprev
        st.dir = -st.dir;          % moved the wrong way
    end
    st.vref = clamp_v(st.vref + st.dir * cc.dV, cc);
end
st.k     = st.k + 1;
st.vprev = v;  st.iprev = i;  st.pprev = p;
vref = st.vref;
end

function y = clamp_v(x, cc)
y = min(max(x, cc.Vmin), cc.Vmax);
end
