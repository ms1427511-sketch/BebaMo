"""Validate project wiring and assets. Does not compile or execute Swift."""
from pathlib import Path
import re, json, plistlib, xml.etree.ElementTree as ET
p=Path(__file__).resolve().parents[1]
s=(p/'BebaMo.xcodeproj/project.pbxproj').read_text()
s=re.sub(r'//[^\n]*','',s)
tokens=re.findall(r'"(?:\\.|[^"\\])*"|[{}()=;,]|[^\s{}()=;,]+',s)
pos=0
def take():
 global pos
 t=tokens[pos];pos+=1;return t
def parse():
 t=take()
 if t=='{':
  result={}
  while tokens[pos]!='}':
   k=take();k=json.loads(k) if k.startswith('"') else k
   assert take()=='='
   result[k]=parse();assert take()==';'
  take();return result
 if t=='(':
  result=[]
  while tokens[pos]!=')':
   result.append(parse())
   if tokens[pos]==',':take()
  take();return result
 return json.loads(t) if t.startswith('"') else t
project=parse();assert pos==len(tokens)
objects=project['objects'];assert project['rootObject'] in objects
for obj in objects.values():
 for key in ('fileRef','mainGroup','productRefGroup','productReference','buildConfigurationList','containerPortal','target','targetProxy','baseConfigurationReference'):
  if key in obj:assert obj[key] in objects,(key,obj)
 for key in ('children','files','targets','buildPhases','buildConfigurations','dependencies'):
  for value in obj.get(key,[]):assert value in objects,(key,value)
 if obj['isa']=='PBXFileReference' and obj['sourceTree']=='<group>': assert (p/obj['path']).exists(),obj
for f in p.rglob('*'):
 if f.suffix in ('.plist','.entitlements','.xcprivacy'):plistlib.loads(f.read_bytes())
 if f.suffix in ('.json',):json.loads(f.read_text())
 if f.suffix in ('.xcscheme',):ET.parse(f)
app=next(o for o in objects.values() if o['isa']=='PBXNativeTarget' and o['name']=='BebaMo')
widget=next(o for o in objects.values() if o['isa']=='PBXNativeTarget' and o['name']=='BebaMoWidget')
assert len(app['dependencies'])==1
assert any(objects[x]['isa']=='PBXCopyFilesBuildPhase' for x in app['buildPhases'])
for target in (app,widget):
 phases=[objects[x] for x in target['buildPhases']]
 resources=next(x for x in phases if x['isa']=='PBXResourcesBuildPhase')
 paths=[objects[objects[f]['fileRef']]['path'] for f in resources['files']]
 assert 'Shared/PrivacyInfo.xcprivacy' in paths
 configs=objects[target['buildConfigurationList']]['buildConfigurations']
 for config in configs:
  settings=objects[config]['buildSettings']
  info=plistlib.loads((p/settings['INFOPLIST_FILE']).read_bytes())
  assert info['SharedGroup']=='$(APP_GROUP)' and info['CloudContainer']=='$(CLOUD_CONTAINER)'
a=plistlib.loads((p/'App/App.entitlements').read_bytes())
w=plistlib.loads((p/'Widget/Widget.entitlements').read_bytes());assert a==w
from PIL import Image
im=Image.open(p/'Assets.xcassets/AppIcon.appiconset/AppIcon.png')
assert im.size==(1024,1024) and im.mode=='RGB'
print('PASS: OpenStep project parses; all object/file references resolve; widget embeds and depends correctly; both targets include privacy manifests; entitlements match; plist/JSON/XML parse; opaque 1024px icon valid.')
print('NOT RUN: Swift compilation, Apple signing, CloudKit operations, simulator/device tests or TestFlight upload.')
