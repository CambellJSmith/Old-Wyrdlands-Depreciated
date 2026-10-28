#!/usr/bin/env python3
"""Original Wyrdlands score. Standard-library MIDI authoring; FluidSynth/FFmpeg rendering.
Run: python tools/compose_soundtrack.py --soundfont /path/GeneralUser-GS.sf2
112 composed bars per cue with recurring verses, pre-choruses, choruses and a bridge.
The Ogg files are the runtime assets; MIDI and catalogue preserve editable scores.
"""
import argparse, concurrent.futures, json, math, pathlib, random, struct, subprocess, tempfile
ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'media/music'
# id, title, BPM, tonic, modal intervals, lead/pad/plucked GM programs, rhythmic energy
MINOR = [0,2,3,5,7,8,10]
DORIAN = [0,2,3,5,7,9,10]
MAJOR = [0,2,4,5,7,9,11]
PHRYGIAN = [0,1,3,5,7,8,10]
CUES = [
('title','The Thread of Wyrd',88,50,DORIAN,[73,48,46],.4),
('wilderness','Where the Old Roads Wander',96,50,DORIAN,[73,48,24],.45),
('night','Lanterns Beyond the Treeline',76,57,MINOR,[11,89,46],.18),
('ice','A Crown of Frozen Stars',82,54,MAJOR,[8,48,10],.25),
('river','The River Remembers',104,55,DORIAN,[73,48,46],.5),
('volcanic','Under the Ember Crown',112,48,PHRYGIAN,[60,48,15],.88),
('mountains','Stone Above the Clouds',86,53,MINOR,[60,48,46],.48),
('water','Across the Silver Water',92,55,MAJOR,[68,48,46],.35),
('village','Smoke Above the Hearths',108,60,MAJOR,[74,48,24],.5),
('city','A Thousand Doors',116,53,MAJOR,[68,48,24],.65),
('home','A Fire Kept for You',80,60,MAJOR,[24,48,46],.12),
('tavern','The Crooked Tankard',120,55,DORIAN,[21,48,24],.8),
('shop','Copper and Candlelight',106,62,MAJOR,[71,48,24],.42),
('castle','Beneath the Royal Banners',100,50,MAJOR,[60,48,46],.7),
('wizard','The Spiral Observatory',90,59,DORIAN,[8,89,46],.25),
('temple','Vigil of Cambell',72,50,DORIAN,[52,48,14],.2),
('graveyard','Names Beneath the Moss',74,57,MINOR,[68,48,46],.12),
('dungeon','The Hollow Below',84,48,PHRYGIAN,[42,89,14],.4),
('camp','Watchfires on the Border',94,52,MINOR,[69,48,24],.5),
('stealth','Footsteps Behind the Wall',110,50,PHRYGIAN,[45,48,24],.38),
('combat','Iron Against the Dark',124,50,MINOR,[60,48,45],1.0),
('siege','Hold the Gates',122,48,MINOR,[61,48,60],1.0),
('victory','The Dawn We Held',108,50,MAJOR,[60,48,46],.75),
('death','A Thread Unravels',70,57,MINOR,[42,48,46],.12),
]
# The chorus returns verbatim as a musical hook, with a bigger final arrangement.
SECTIONS = [
    (0,4,'intro','Introduction',.32),
    (4,20,'verse','Verse 1',.62),
    (20,24,'prechorus','Pre-chorus 1',.78),
    (24,40,'chorus','Chorus 1',1.0),
    (40,56,'verse','Verse 2',.68),
    (56,60,'prechorus','Pre-chorus 2',.85),
    (60,76,'chorus','Chorus 2',1.0),
    (76,92,'bridge','Bridge: departure and rebuild',.42),
    (92,108,'chorus','Final chorus',1.12),
    (108,112,'outro','Outro',.35),
]
TOTAL_BARS = SECTIONS[-1][1]

def vlq(n):
    b = [n & 127]
    while n >> 7:
        n >>= 7; b.insert(0,(n & 127)|128)
    return bytes(b)

def compose(cue, index):
    ident,title,bpm,tonic,scale,programs,energy = cue
    rng = random.Random(742913 + index*1231)
    events = []
    def event(beat,data): events.append((round(beat*480),data))
    def note(ch,pitch,beat,duration,velocity):
        event(beat,bytes([0x90|ch,max(0,min(127,pitch)),max(1,min(120,round(velocity)))]))
        event(beat+duration,bytes([0x80|ch,max(0,min(127,pitch)),0]))
    def degree(d,octave=0): return tonic+scale[d%7]+12*(d//7+octave)

    # Compose separate eight-bar melodic sentences, rather than relabel one loop.
    # Notes are (onset in bar, scale degree, duration). Repeated hook rhythms
    # create identity; antecedent/consequent endings provide question and answer.
    verse_harmony = [0,5,3,4,0,3,1,4]
    chorus_harmony = [0,3,5,4,0,3,4,0]
    bridge_harmony = [2,5,1,1,3,5,4,4]
    pre_harmony = [1,3,4,4]
    signature = rng.choice([[0,2,4,2],[0,4,3,2],[2,4,5,4],[0,2,5,4]])
    verse=[]; chorus=[]; bridge=[]
    for bar in range(8):
        root=verse_harmony[bar]
        v=[(0,root+2,.7),(.9,root+rng.choice([0,2,4]),.45),
           (1.6,root+4,.9),(2.8,root+2,.75)]
        if bar in [3,7]: v=[(0,root+2,1.25),(1.5,root,1.8)]
        verse.append(v)
        # The title hook occupies the first two bars and returns in bars five/six.
        h=signature if bar%4==0 else ([4,3,2,1] if bar%4==1 else [2,4,2,0])
        if bar%4==0:
            c=[(0,h[0]+7,1.4),(1.5,h[1]+7,.4),(2,h[2]+7,1.6)]
        elif bar%4==1:
            c=[(0,h[0]+7,.65),(.75,h[1]+7,.65),(1.5,h[2]+7,1.8)]
        elif bar%4==2:
            c=[(0,chorus_harmony[bar]+9,1.8),(2,chorus_harmony[bar]+7,1.6)]
        else:
            c=[(0,11 if bar==3 else 9,1.3),(1.5,8 if bar==3 else 7,2.1)]
        chorus.append(c)
        # The bridge leaves the hook behind: lower register, long displaced phrases,
        # a new harmonic centre and a held dominant before the final return.
        br=bridge_harmony[bar]
        bridge.append([(.5,br+2,2.6)] if bar<4 else [(0,br+4,1.6),(2,br+2,1.6)])
    pre=[[(0,1+i,.65),(1,3+i,.65),(2,4+i,1.6)] for i in range(4)]
    for ch,program in enumerate([programs[0],programs[1],programs[2],42,60]):
        event(0,bytes([0xc0|ch,program]))
        event(0,bytes([0xb0|ch,10,[82,48,30,66,92][ch]]))
        event(0,bytes([0xb0|ch,91,38]))
    event(0,b'\xff\x03'+vlq(len(title.encode()))+title.encode())
    event(0,b'\xff\x51\x03'+round(60000000/bpm).to_bytes(3,'big'))
    event(0,b'\xff\x58\x04\x04\x02\x18\x08')
    score_sections=[]
    for first,last,kind,label,dynamic in SECTIONS:
        event(first*4,b'\xff\x06'+vlq(len(label))+label.encode())
        progression={'verse':verse_harmony,'chorus':chorus_harmony,
                     'bridge':bridge_harmony,'prechorus':pre_harmony,
                     'intro':[0,3,5,4],'outro':[3,4,0,0]}[kind]
        score_sections.append({'name':label,'kind':kind,'start_bar':first,'end_bar':last,
            'start_seconds':round(first*240/bpm,3),'end_seconds':round(last*240/bpm,3),
            'dynamic':dynamic,'harmony_scale_degrees':progression})
        for bar in range(first,last):
            local=bar-first; beat=bar*4; root=progression[local%len(progression)]
            build=(.7+.6*local/15) if kind=='bridge' else 1.0
            if kind=='prechorus': build=.8+.3*local/3
            vel=dynamic*build*70*(.95+.05*math.sin(math.pi*(local+.5)/(last-first)))
            # Distinct accompaniment: sustained verse, wide chorus voicings,
            # bass inversion and an exposed high pedal in the bridge.
            chord=[root,root+2,root+4] if kind!='chorus' else [root,root+4,root+9]
            for d in chord: note(1,degree(d,-1),beat+.03,3.82,vel*.65)
            bass=root if kind!='bridge' else root+2
            bass_onsets=[0,2] if kind in ['chorus','prechorus'] else [0]
            if energy>.7 and kind=='chorus': bass_onsets=[0,1.5,2,3.5]
            for onset in bass_onsets: note(3,degree(bass,-2),beat+onset,.4 if len(bass_onsets)>2 else 1.8 if len(bass_onsets)==2 else 3.75,vel*.85)
            if kind=='bridge':
                if local%2==0: note(2,degree(4,1),beat+.5,5.5,vel*.4)
            else:
                count=8 if kind in ['chorus','prechorus'] else 4
                if kind in ['intro','outro']: count=2
                pattern=[0,2,4,2,0,4,2,4] if kind!='chorus' else [0,4,7,4,2,4,7,4]
                for j in range(count):
                    note(2,degree(root+pattern[j]),beat+j*4/count,.38 if count==8 else .7,vel*(.55 if j%2 else .7))
            if kind=='verse': phrase=verse[local%8]
            elif kind=='chorus': phrase=chorus[local%8]
            elif kind=='bridge': phrase=bridge[local%8]
            elif kind=='prechorus': phrase=pre[local%4]
            elif kind=='intro': phrase=[(0,signature[local]+7,2.7)]
            else: phrase=[(0,[9,8,7,7][local],3.4)]
            for onset,d,length in phrase:
                # Verse 2 develops only the final response; chorus melody stays intact.
                if kind=='verse' and first==40 and local>=12 and onset<2: d+=2
                note(0,degree(d),beat+onset,length,vel*(1.0 if onset==0 else .9))
                if kind=='chorus' and (first==92 or local>=8):
                    note(4,degree(d-2,-1),beat+onset+.02,length*.95,vel*(.55 if first==92 else .32))
            if kind=='verse' and first==40 and local%2==1:
                note(4,degree(root+4,-1),beat+3.55,.35,vel*.4)
            if energy>.35 and kind not in ['intro','outro']:
                # Chorus backbeat and eighth-note drive; bridge removes the hats,
                # switches to half time, then builds toms into the final chorus.
                if kind=='bridge':
                    if local%2==0: note(9,36,beat,.2,vel*.7*energy)
                    note(9,41,beat+2,.25,vel*.5*energy)
                    if local>=12:
                        for j in range(4): note(9,45,beat+j,.2,vel*(.3+.1*j)*energy)
                else:
                    kicks=[0,1.5,2,3.5] if kind=='chorus' and energy>.7 else [0,2]
                    for j in kicks: note(9,36,beat+j,.18,vel*.75*energy)
                    for j in [1,3]: note(9,38 if energy>.7 else 41,beat+j,.2,vel*.68*energy)
                    if energy>.55:
                        for j in range(8 if kind=='chorus' else 4):
                            note(9,42,beat+j*(.5 if kind=='chorus' else 1),.08,vel*(.25 if j%2==0 else .16))
                if local==0 and kind=='chorus': note(9,49,beat,1.2,vel*.5)
                if local==last-first-1 and kind=='prechorus':
                    for j in range(4): note(9,47,beat+2+j*.5,.16,vel*(.4+j*.1))
    event(TOTAL_BARS*4,b'\xff\x2f\x00')
    events.sort(key=lambda x:x[0])
    track=bytearray(); previous=0
    for tick,data in events: track+=vlq(tick-previous)+data; previous=tick
    path=OUT/'source'/f'{ident}.mid'
    path.write_bytes(b'MThd'+struct.pack('>IHHH',6,0,1,480)+b'MTrk'+struct.pack('>I',len(track))+track)
    return {'id':ident,'title':title,'bpm':bpm,'bars':TOTAL_BARS,
        'seconds':round(TOTAL_BARS*240/bpm+4,3),'path':f'res://media/music/{ident}.ogg',
        'sections':score_sections,'melodic_material':{'verse':verse,'chorus':chorus,'bridge':bridge,'prechorus':pre},
        'hook_scale_degrees':signature,'tonic_midi':tonic,'scale':scale,'programs':programs}

def render(entry,soundfont):
    ident=entry['id']
    with tempfile.TemporaryDirectory(prefix='wyrd-score-') as tmp:
        wav=pathlib.Path(tmp)/'render.wav'
        subprocess.run(['fluidsynth','-ni','-R','.32','-C','.18','-g','.65','-r','44100','-F',str(wav),str(soundfont),str(OUT/'source'/f'{ident}.mid')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
        # Static peak normalization preserves the composed section dynamics. Gentle end fades
        # and a complete cadence make whole-cue looping safe without a sudden sample edge.
        stats=subprocess.run(['ffmpeg','-hide_banner','-i',str(wav),'-af','volumedetect','-f','null','-'],capture_output=True,text=True,check=True)
        import re
        peak=float(re.search(r'max_volume: ([\-\d.]+)',stats.stderr).group(1))
        duration=entry['seconds']
        subprocess.run(['ffmpeg','-v','error','-y','-i',str(wav),'-af',f'volume={-2-peak}dB,apad,afade=t=in:d=0.12,afade=t=out:st={duration-2.8}:d=2.8','-t',str(duration),'-c:a','libvorbis','-q:a','5','-metadata',f'title={entry["title"]}','-metadata','artist=Wyrdlands Original Score','-metadata','album=Threads of Wyrd',str(OUT/f'{ident}.ogg')],check=True)
    print(f'Rendered {ident}: {duration:.1f}s',flush=True)

if __name__=='__main__':
    parser=argparse.ArgumentParser(); parser.add_argument('--soundfont',type=pathlib.Path); parser.add_argument('--scores-only',action='store_true'); args=parser.parse_args()
    (OUT/'source').mkdir(parents=True,exist_ok=True)
    entries=[compose(cue,i) for i,cue in enumerate(CUES)]
    (OUT/'catalogue.json').write_text(json.dumps({'album':'Threads of Wyrd','tracks':entries},indent=2)+'\n')
    if not args.scores_only:
        if not args.soundfont or not args.soundfont.is_file(): parser.error('--soundfont must point to a GeneralUser GS soundfont')
        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool: list(pool.map(lambda e:render(e,args.soundfont),entries))
