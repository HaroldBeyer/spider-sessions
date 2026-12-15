// Two independent signal paths. All sounds are synthesized locally.
(() => {
  let ctx, paper, effects, band, timer, current = -1;
  function ready() {
    if (!window.AudioContext) return false;
    if (!ctx) {
      ctx = new AudioContext();
      paper = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
      const samples = paper.getChannelData(0);
      for (let k=0;k<samples.length;k++) samples[k]=Math.random()*2-1;
    }
    if (ctx.state==='suspended') ctx.resume();
    return true;
  }
  function bus(level) {
    const out=ctx.createGain();
    out.gain.value=level;
    out.connect(ctx.destination);
    return out;
  }
  function fade(out) {
    if (!out) return;
    out.gain.setTargetAtTime(0,ctx.currentTime,.025);
    setTimeout(()=>out.disconnect(),180);
  }
  function envelope(out,t,attack,length,volume) {
    const g=ctx.createGain();
    g.gain.setValueAtTime(0,t);
    g.gain.linearRampToValueAtTime(volume,t+attack);
    g.gain.exponentialRampToValueAtTime(.00001,t+length);
    g.connect(out);
    return g;
  }
  function tone(out,t,hz,length,volume,attack=.006,end=hz) {
    const o=ctx.createOscillator();
    o.frequency.setValueAtTime(hz,t);
    if(end!==hz)o.frequency.exponentialRampToValueAtTime(end,t+length*.72);
    o.connect(envelope(out,t,attack,length,volume));
    o.start(t); o.stop(t+length);
  }
  function brush(out,t,hz,length,vol,attack=.003) {
    const src=ctx.createBufferSource(), filter=ctx.createBiquadFilter();
    src.buffer=paper;
    filter.type='bandpass';
    filter.frequency.setValueAtTime(hz,t);
    filter.frequency.exponentialRampToValueAtTime(hz*.52,t+length);
    filter.Q.value=.85;
    src.connect(filter).connect(envelope(out,t,attack,length,vol));
    src.start(t,Math.random()*.55,length);
  }
  // Stagger the partials' decay so a pluck mellows as it rings.
  const voices={
    felt:[1,.34,.15,.07,.032], nylon:[1,.56,.14,.12,.045,.02],
    velvet:[1,.18,.08,.022], steel:[1,.42,.29,.12,.09,.04,.025],
    bell:[1,.25,.06,.025]
  };
  function note(out,t,key,duration,vol,voice='felt') {
    const f=440*2**((key-69)/12);
    const soft=voice==='velvet', metal=voice==='bell';
    voices[voice].forEach((weight,i)=>{
      const ratio=metal?[1,2.01,3.98,5.43][i]:(i+1)*(1+i*i*.00017);
      tone(out,t,f*ratio,duration/(1+i*.36),vol*weight,soft?.065:.006);
    });
    if(voice==='steel'||voice==='nylon')brush(out,t,2400,.052,vol*.25);
    if(voice==='felt'||soft)tone(out,t,f*1.003,duration*.87,vol*.35,.035);
  }
  // Breathy attack and vowel resonances for a descending cartoon laugh.
  function heckle(out,t){
    [246,285,235,202,163].forEach((pitch,i)=>{
      const start=t+[0,.19,.37,.53,.74][i], length=i===4?.31:.17;
      brush(out,start,1700,.117,.23,.015);
      const voice=ctx.createOscillator();
      voice.type='sawtooth';
      voice.frequency.setValueAtTime(pitch*.86,start);
      voice.frequency.linearRampToValueAtTime(pitch*1.12,start+.045);
      voice.frequency.exponentialRampToValueAtTime(pitch*.68,start+length);
      for(const [hz,level] of [[760,.47],[1180,.37],[2650,.15]]){
        const vowel=ctx.createBiquadFilter();
        vowel.type='bandpass';
        vowel.Q.value=5;
        vowel.frequency.value=hz-i*25;
        voice.connect(vowel).connect(envelope(out,start+.019,.032,length,level));
      }
      voice.start(start);voice.stop(start+length);
    });
    // A fluttering low rasp with a short squeak after the pause.
    const tail=t+1.18;
    for(let i=0;i<28;i++){
      const at=tail+i*.014+i*i*.00042;
      const pitch=155-i*3+Math.sin(i*1.84)*26;
      tone(out,at,pitch,.058,.24,.002,pitch*.45);
      brush(out,at,550+i*7,.054,.33);
    }
    tone(out,tail+.85,221,.105,.17,.004,78);
    brush(out,tail+.85,690,.095,.25);
  }
  window.sessionEffect=(kind,count=1)=>{
    if(kind==='mute'){fade(effects);effects=null;return;}
    if(!ready())return;
    effects ||= bus(.77);
    const t=ctx.currentTime+.008;
    const slide=(time,level)=>{
      brush(effects,time,3100+Math.random()*700,.115,level,.022);
      brush(effects,time+.035,1250,.058,level*.78);
      tone(effects,time+.039,218+Math.random()*36,.06,level*.35,.002,98);
    };
    if(kind==='loss')return heckle(effects,t+.22);
    if(kind==='deal'){
      for(let i=0;i<count;i++)slide(t+i*.052,.22);
    }else if(kind==='pick')brush(effects,t,4250,.085,.23,.012);
    else if(kind==='move')slide(t,.36);
    else if(kind==='undo'){slide(t,.21);slide(t+.09,.15);}
    else if(kind==='invalid')tone(effects,t,180,.19,.12,.01,102);
    else {
      const phrase={
        hint:[76,83],run:[67,71,74,79],win:[60,64,67,72,76,79,84],
      }[kind];
      if(!phrase)return;
      const delay=kind==='hint'?0:.16;
      phrase.forEach((key,i)=>note(effects,t+delay+i*.117,
        key,kind==='hint'?.6:1.75,.115,'bell'));
      if(kind==='win') [48,55,64].forEach(k=>note(effects,t+.86,k,3,.09));
    }
  };

  // Each arrangement has its own tempo, eight chords, picking pattern and groove.
  // Chords are [bass MIDI note, third, colour tone].
  const sessions=[
    [66,'felt',[[38,3,10],[34,4,11],[41,4,9],[36,4,14],[38,3,14],[43,3,10],[34,4,11],[33,4,10]],'0.1.2.3.4...2...','................'],
    [74,'steel',[[40,3,14],[36,4,11],[43,4,14],[38,4,9],[40,3,10],[41,4,11],[36,4,14],[35,4,10]],'0.1...2.3.2.1...','x.......x.x.....'],
    [90,'nylon',[[38,3,14],[36,4,9],[43,4,14],[38,3,10],[41,4,11],[36,4,14],[43,4,9],[38,3,14]],'0.12..3.2.14..2.','x.....x.x.....x.'],
    [99,'velvet',[[42,3,10],[38,4,11],[45,4,9],[40,4,14],[42,3,14],[38,4,11],[37,3,10],[40,4,9]],'..2...3...1...4.','x...x...x...x...'],
    [104,'felt',[[41,4,11],[40,3,10],[38,3,10],[43,4,10],[36,4,11],[45,3,10],[38,3,10],[43,4,10]],'..2..3....1..4..','x...x...x...x...'],
    [98,'nylon',[[36,4,9],[41,4,11],[43,4,10],[36,4,9],[45,3,10],[38,3,10],[43,4,10],[36,4,14]],'0..12.3..1.24.2.','x..x..x.x..x..x.'],
    [82,'steel',[[40,3,10],[43,4,14],[38,4,9],[45,3,10],[36,4,11],[43,4,14],[38,4,14],[40,3,10]],'0.1.2..3.12.4...','x.....x.x.x.....']
  ];
  window.sessionTrack=(id)=>{
    if(id===current)return;
    clearInterval(timer);fade(band);band=null;current=id;
    if(id<0||!ready())return;
    const [bpm,voice,chords,pick,kicks]=sessions[id];
    const output=band=bus(.38), room=ctx.createDelay(), wet=ctx.createGain();
    room.delayTime.value=60/bpm*.375;
    wet.gain.value=.15;
    room.connect(wet).connect(output);
    const strings=ctx.createGain();
    strings.connect(room);strings.connect(output);
    const step=15/bpm;
    let n=0,time=ctx.currentTime+.035;
    function tick(){
      if(time<ctx.currentTime)time=ctx.currentTime+.025;
      while(time<ctx.currentTime+.22){
        const beat=n%16, bar=Math.floor(n/16), phase=Math.floor(bar/8)%4;
        const [root,third,extra]=chords[bar%8];
        const keys=[root+12,root+19,root+12+third,root+12+extra,root+24];
        const t=time+Math.random()*.009, v=.103+Math.random()*.022;
        if(!beat){
          note(strings,t,root,step*17,.145,'velvet');
          [keys[2],keys[1],keys[3]].forEach((key,i)=>
            note(strings,t+i*.032,key,step*22,.048,'velvet'));
        }
        if(pick[beat]!=='.' && !(phase===3&&beat>9)){
          const key=keys[+pick[beat]];
          note(strings,t,key,step*10,v,voice);
          if(id===4||id===5)note(strings,t+.022,keys[1],step*5,.055,voice);
        }
        if(bar%2===1&&[2,8,11].includes(beat)&&phase!==3){
          const k=keys[(phase+bar+beat)%4]+12;
          note(strings,t,k,step*12,.071,id===2?'nylon':'felt');
        }
        if(kicks[beat]==='x')tone(output,t,111,.26,.17,.009,46);
        if(id>=2&&beat%4===2)brush(output,t,6300,.115,.045,.013);
        if(id>0&&beat%8===4)brush(output,t,1550,.19,.074,.01);
        if((id===4||id===5||id===6)&&beat===8)note(strings,t,root+7,step*7,.115,'nylon');
        if(id===5&&[3,7,10,14].includes(beat))tone(output,t,430,.106,.067,.002,290);
        time+=step;n++;
      }
    }
    tick();timer=setInterval(tick,70);
  };
})();
