function test_verification_window()
% Run with addpath('tests'); test_verification_window
groups = [0;100;200;300;500;505]/1000;
[t,v] = verificationWindow(groups,[100 300 500]/1000,0.01);
assert(all(abs(t-[0;100;110;200;300;310;500;505]/1000)<1e-12));
assert(isequal(v,[0;2;1;0;2;1;2;0]));
assert(isequal(find(v>=2),[2;5;7]));
assert(isequal(find(v>=1),[2;3;5;6;7]));
[t,v] = verificationWindow([0;0.01;0.02;0.025],[0 0.01],0.01);
assert(numel(t)==4 && isequal(v,[2;2;0;0]));
[t,v] = verificationWindow(groups,[],0.01);
assert(isequal(t,groups) && ~any(v));
for kind = {'uint8','uint16','uint32','uint64'}
    sample = cast(0,kind{1});
    x = floorUnsignedValue([16.4 16.9 17.0],sample);
    assert(isequal(x,[16 16 17]));
    assert(isequal(floorUnsignedValue(single(16.9),sample),single(16)));
    assert(isequal(floorUnsignedValue([-0.1 256],sample),[-1 256]));
end
assert(floorUnsignedValue(16.9,single(0))==16.9);
assert(floorUnsignedValue(16.9,int16(0))==16.9);
end
