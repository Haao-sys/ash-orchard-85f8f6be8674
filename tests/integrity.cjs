'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const root=path.resolve(__dirname,'..');
const list=fs.readFileSync(path.join(root,'SHA256SUMS.txt'),'utf8').trim().split(/\r?\n/);
for(const line of list){
 const [_,hash,rel]=line.match(/^([a-f0-9]{64})  (.+)$/);
 const file=path.resolve(root,rel);
 if(!file.startsWith(root+path.sep)||crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex')!==hash)throw Error('Unexpected content: '+rel);
}
console.log('Verified',list.length,'files.');
