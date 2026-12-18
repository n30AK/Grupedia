import {readFile,writeFile} from 'node:fs/promises';
const url=new URL('./android/app/src/main/AndroidManifest.xml',import.meta.url);
let xml=await readFile(url,'utf8');
for(const name of ['CAMERA','RECORD_AUDIO']) if(!xml.includes(`android.permission.${name}"`)) xml=xml.replace('</manifest>',`    <uses-permission android:name="android.permission.${name}" />\n</manifest>`);
await writeFile(url,xml);
