let ctx, loop, bus;
window.sessionTrack = function(i) {
  clearInterval(loop);
  if(bus) bus.disconnect();
  if(i<0) return;
  ctx ||= new AudioContext();
  ctx.resume();
  bus=ctx.createGain();
  bus.gain.value=.45;
  bus.connect(ctx.destination);
  const [tempo,wave,bass,melody,kicks] = [
    [78,'triangle',[0,-4,-2,-5],[12,19,15,19,24,19,22,19],'1000000010100000'],
    [176,'sawtooth',[0,1,-2,-1],[12,13,12,19,18,13,12,6],'1010111010101111'],
    [132,'square',[0,5,-2,0],[12,14,15,19,22,19,17,14],'1001001010010010'],
    [136,'sawtooth',[0,0,3,-2],[0,12,7,0,15,7,19,12],'1000100010001000'],
    [118,'triangle',[0,5,7,5],[16,19,23,24,19,16,14,19],'1000100010001000'],
    [108,'sine',[0,7,5,7],[19,24,21,19,16,19,14,16],'1001010010010010'],
    [112,'square',[0,3,5,-2],[0,7,12,15,12,7,10,7],'1000001010100000']
  ][i];
  let n=0,t=ctx.currentTime+.02;
  const step=15/tempo;
  function play(f,type,len,v,end) {
    const o=ctx.createOscillator(),g=ctx.createGain();
    o.type=type;
    o.frequency.setValueAtTime(f,t);
    if(end)o.frequency.exponentialRampToValueAtTime(end,t+len);
    g.gain.setValueAtTime(0,t);
    g.gain.linearRampToValueAtTime(v,t+.006);
    g.gain.exponentialRampToValueAtTime(.0001,t+len);
    o.connect(g).connect(bus);
    o.start(t); o.stop(t+len);
  }
  function tick(){
    if(t<ctx.currentTime)t=ctx.currentTime+.01;
    while(t<ctx.currentTime+.18){
      const k=n%16,root=55*2**(bass[(n>>4)%4]/12);
      if(kicks[k]=='1')play(155,'sine',.17,.44,38);
      if(k%8===4)play(310,'triangle',.11,.16,82);
      if(k%4===2||i===1)play(6500,'square',.028,.028,2600);
      if(n%4===0||kicks[k]=='1'||(i===4&&k%4===3))play(root*(i===4&&k%4===3?2:1),'triangle',step*3,.32);
      if(i===1||n%2===0||(i===5&&k%4===3)){
        const note=melody[((n>>1)+2*((n>>6)%4))%8];
        play(root*2*2**(note/12),wave,step*(i===0?6:2),wave==='sine'||wave==='triangle'?.17:.063);
      }
      n++;t+=step;
    }
  }
  tick();loop=setInterval(tick,55);
};
