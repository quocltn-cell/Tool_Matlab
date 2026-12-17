function [time,levels] = verificationWindow(groups,points,step)
% ZOH levels: 2 for the first sample, 1 for the rest of an active group.
% Consecutive O groups each start a checkpoint even if the value repeats.
groups = groups(:);
active = ismember(groups,points);
active(end) = false; % trailing sentinel after testcase end
start = find(active);
% Use the same grid origin as the harness to avoid a late falling edge.
stop = (round(groups(start)/step) + 1)*step;
next = groups(start+1);
inside = stop < next - 8*eps(max(1,abs(next)));
[time,order] = sort([groups;stop(inside)]);
levels = [2*double(active);ones(nnz(inside),1)];
levels = levels(order);
end
