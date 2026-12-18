import {mkdir,copyFile,writeFile,rm} from 'node:fs/promises';
const dir=new URL('./www/',import.meta.url);
await rm(dir,{recursive:true,force:true});await mkdir(dir,{recursive:true});
for(const name of ['index.html','locker.html','studio.html','mojok-call.js','atur-suasana.html','mojok-demo.html','opsi-1.html','ruang-senja.html','podcast.html','wrapped.html','undangan.html']) await copyFile(new URL('../'+name,import.meta.url),new URL(name,dir));
const key=process.env.GRUPEDIA_SUPABASE_PUBLISHABLE_KEY||'';
if(key&&!/^sb_publishable_[A-Za-z0-9_-]+$/.test(key))throw Error('Only a Supabase publishable key is allowed.');
await writeFile(new URL('grupedia-config.js',dir),`window.GRUPEDIA_CONFIG=Object.freeze(${JSON.stringify({publishableKey:key})});\n`);
console.log(key?'Web bundle prepared.':'Preview bundle prepared: sign-in is disabled until configured.');
