#!/usr/bin/env python3
"""Decode every shipped cue; check length, headroom, audible sections and dynamic contrast."""
import concurrent.futures, json, pathlib, subprocess
import numpy as np
ROOT=pathlib.Path(__file__).resolve().parents[1]
catalogue=json.loads((ROOT/'media/music/catalogue.json').read_text())
def validate(entry):
    path=ROOT/entry['path'].removeprefix('res://')
    raw=subprocess.run(['ffmpeg','-v','error','-i',str(path),'-f','f32le','-ac','2','-ar','12000','-'],check=True,capture_output=True).stdout
    samples=np.frombuffer(raw,dtype='<f4').reshape(-1,2)
    seconds=len(samples)/12000
    assert seconds>=180,(path,'under 3 minutes',seconds)
    assert abs(seconds-entry['seconds'])<.1,(path,'wrong duration',seconds)
    assert np.isfinite(samples).all() and np.max(np.abs(samples))<.99,(path,'clipping/invalid')
    levels=[]
    for section in entry['sections']:
        start=int((section['start_seconds']+1)*12000);end=int((section['end_seconds']-1)*12000)
        rms=float(np.sqrt(np.mean(samples[start:end]**2)))
        assert rms>.0001,(path,'silent section',section['name'])
        levels.append(20*np.log10(rms))
    contrast=max(levels)-min(levels)
    assert contrast>=8,(path,'insufficient section dynamics',contrast)
    return {'id':entry['id'],'seconds':round(seconds,3),'section_rms_db':[round(float(x),2) for x in levels],'section_contrast_db':round(float(contrast),2),'peak_db':round(float(20*np.log10(np.max(np.abs(samples)))),2)}
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool: results=list(pool.map(validate,catalogue['tracks']))
output=ROOT/'media/music/validation.json'
output.write_text(json.dumps(results,indent=2)+'\n')
print('SOUNDTRACK_AUDIO_PASSED: %d cues, %.1f minutes; minimum section contrast %.1f dB'%(len(results),sum(x['seconds'] for x in results)/60,min(x['section_contrast_db'] for x in results)))
