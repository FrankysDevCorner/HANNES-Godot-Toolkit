// Run from the test project with Node 22+ and the unchanged HANNES v1.5.4 developer tree.
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import fs from 'node:fs';
import {deflateSync} from 'node:zlib';
const load=p=>import(pathToFileURL(resolve(process.argv[2],'src',p)));
const {executeOperation:op}=await load('engine/nodes/registry.js');
const {terrainGlb}=await load('editor/export/godot/glb.js');
const n=Number(process.argv[3]||128);
const data=op('math-expression',{}, {resolution:n,expression:'0.60 - 0.18*y + 0.065*sin(3*pi*x)*cos(2*pi*y) + 0.025*sin(5*pi*y)'});
const points=a=>a.map(([x,y])=>({x,y}));
const river=op('river-path',{heightmap:data},{points:points([[.75,0],[.64,.28],[.82,.52],[.70,.78],[.74,1]]),width:4,shoulder:6,depth:.03,fall:.17});
const road=op('road-path',{heightmap:river.heightmap},{points:points([[.1,.95],[.34,.72],[.50,.50],[.29,.34],[.24,.08]]),width:4,shoulder:4,profile:'Grade between points'});
let field=road.heightmap;
const pads=[];
for(const [x,y,rotation] of [[.5,.5,0],[.29,.34,15],[.34,.72,-30]]){
 const pad=op('building-pad',{heightmap:field},{x,y,rotation,placed:true,width:13,length:11,transition:4});
 field=pad.heightmap;pads.push(pad.mask.data);
}
// Embed an original mask-derived colour map via the HANNES texture input.
const be=x=>{const b=Buffer.alloc(4);b.writeUInt32BE(x>>>0);return b};
function chunk(name,bytes){
 const b=Buffer.concat([Buffer.from(name),bytes]);let crc=-1;
 for(const v of b){crc^=v;for(let j=0;j<8;j++)crc=(crc>>>1)^((crc&1)?0xedb88320:0)}
 return Buffer.concat([be(bytes.length),b,be(~crc)]);
}
const px=Buffer.alloc(n*(1+n*3));
for(let i=0;i<n*n;i++){
 const c=field.data[i],q=5*Math.sin(i*53.49)*Math.sin(i*11.21);
 const rgb=[68+c*75+q,108+55*c+q,56+57*c+q];
 for(const [mask,col] of [[river.mask.data[i],[89,103,103]],[road.mask.data[i],[158,132,100]],[Math.max(...pads.map(a=>a[i])),[171,150,108]]])
 for(let j=0;j<3;j++)rgb[j]+=(col[j]-rgb[j])*mask;
 px.set(rgb,i*3+Math.floor(i/n)+1);
}
const albedo=Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',Buffer.concat([be(n),be(n),Buffer.from([8,2,0,0,0])])),chunk('IDAT',deflateSync(px)),chunk('IEND',Buffer.alloc(0))]);
fs.mkdirSync('examples',{recursive:true});
fs.writeFileSync('examples/Valley'+n+'.glb',terrainGlb(field,{size:100,collision:false,images:{albedo}}));
if(n===128)fs.writeFileSync('examples/WithCollision.glb',terrainGlb(field,{collision:true}));
