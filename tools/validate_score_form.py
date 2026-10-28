#!/usr/bin/env python3
"""Read actual MIDI note events to verify song form, returning hooks and distinct bridges."""
import json, pathlib
ROOT=pathlib.Path(__file__).resolve().parents[1]
catalogue=json.loads((ROOT/'media/music/catalogue.json').read_text())

def read_midi(path):
    data=path.read_bytes(); pos=22; tick=0; active={}; notes=[]; markers=[]
    def vlq():
        nonlocal pos
        value=0
        while True:
            b=data[pos];pos+=1;value=(value<<7)|(b&127)
            if not b&128:return value
    while pos<len(data):
        tick+=vlq();status=data[pos];pos+=1
        if status==255:
            kind=data[pos];pos+=1;n=vlq();text=data[pos:pos+n];pos+=n
            if kind==6:markers.append((tick,text.decode()))
            continue
        channel=status&15;command=status&240
        pitch=data[pos];pos+=1
        if command in [192,208]:continue
        velocity=data[pos];pos+=1
        if command==144 and velocity:
            assert (channel,pitch) not in active, (path,'overlapping same-pitch notes')
            active[channel,pitch]=tick
        elif command==128 or (command==144 and velocity==0):
            start=active.pop((channel,pitch))
            notes.append((channel,start,pitch,tick-start))
    assert not active,(path,'hanging notes')
    return sorted(notes),markers,tick

def material(notes,section,channel):
    start=section['start_bar']*1920;end=section['end_bar']*1920
    return [(tick-start,pitch,duration) for ch,tick,pitch,duration in notes if ch==channel and start<=tick<end]

results=[]
for cue in catalogue['tracks']:
    notes,markers,end=read_midi(ROOT/'media/music/source'/f'{cue["id"]}.mid')
    sections=cue['sections']
    assert [s['kind'] for s in sections]==['intro','verse','prechorus','chorus','verse','prechorus','chorus','bridge','chorus','outro']
    assert markers==[(s['start_bar']*1920,s['name']) for s in sections],cue['id']
    assert end==112*1920,(cue['id'],'incorrect bar count')
    choruses=[s for s in sections if s['kind']=='chorus']
    hook=material(notes,choruses[0],0)
    assert hook and all(material(notes,s,0)==hook for s in choruses),(cue['id'],'chorus hook does not return')
    chords=material(notes,choruses[0],1)
    assert all(material(notes,s,1)==chords for s in choruses),(cue['id'],'chorus harmony does not return')
    verse=material(notes,sections[1],0);bridge=material(notes,sections[7],0)
    assert verse!=hook and bridge!=verse and bridge!=hook,(cue['id'],'sections reuse same melody')
    # Distinct rhythm, not only transposition or different section labels.
    assert [(t,d) for t,p,d in hook]!=[(t,d) for t,p,d in verse]
    assert [(t,d) for t,p,d in bridge]!=[(t,d) for t,p,d in verse]
    assert material(notes,sections[7],1)!=chords,(cue['id'],'bridge harmony does not depart')
    assert len(material(notes,choruses[-1],4))>len(material(notes,choruses[0],4)),(cue['id'],'final chorus does not expand')
    results.append({'id':cue['id'],'bars':112,'chorus_returns':3,'chorus_lead_notes':len(hook),'distinct_verse_bridge_rhythms':True,'expanded_final_chorus':True})
(ROOT/'media/music/form_validation.json').write_text(json.dumps(results,indent=2)+'\n')
print('SCORE_FORM_PASSED: %d scores; distinct verses/bridges, three matching chorus returns, expanded finales'%len(results))
