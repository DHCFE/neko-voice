'use strict'
const $=s=>document.querySelector(s)
let state='idle'
const [basePoint,dx,dy,dz]=[[48.861491680145264, 72.7308201789856], [56.38810992240906, 72.55261600017548], [49.61076378822327, 79.75943148136139], [50.14071464538574, 69.66249227523804]]
function project(x,y,z){
 return basePoint.map((v,i)=>v+x*(dx[i]-v)-y*(dy[i]-v)+z*(dz[i]-v))
}
function place(el,coords){
 let [x,y,z,w,h]=coords,[a,b]=project(x,y,z)
 el.classList.add('part')
 Object.assign(el.style,{left:a+'cqw',top:b+'cqw',width:w*7.6+'cqw',height:h*7.6+'cqw'})
}
document.querySelectorAll('[data-xyz]').forEach(el=>place(el,el.dataset.xyz.split(' ').map(Number)))
const sky=$('#sky'),pen=sky.getContext('2d'),still=matchMedia('(prefers-reduced-motion: reduce)').matches
let flight=0,success=0
function scene(){
 const t=still?0:performance.now()/1000
 const rect=(x,y,w,h,c)=>{pen.fillStyle=c;pen.fillRect(Math.floor(x),Math.floor(y),w,h)}
 const ink='#382a4a',cream='#fff4cd',pink='#ff8990',gold='#ffcd83'
 function disk(x,y,r,c){for(let j=-r;j<=r;j++){let w=Math.floor(Math.sqrt(r*r-j*j));rect(x-w,y+j,2*w+1,1,c)}}
 function sprite(x,y,rows,colors,scale=1){rows.forEach((row,j)=>[...row].forEach((v,i)=>{if(colors[v])rect(x+i*scale,y+j*scale,scale,scale,colors[v])}))}
 pen.clearRect(0,0,192,89)
 pen.save()
 pen.translate(62,-11)
 const bob=['record','play'].includes(state)?Math.floor(Math.sin(t*6)*1.5):0
 const palette={x:ink,w:cream,s:'#efb191',p:pink,h:'#645181',b:'#87e7dc',r:'#df6076',y:gold}
 sprite(66,33+bob,[
 '..........xxxxxxxxx..........',
 '.....xx.xxhhhhhhhhhxx.xx.....',
 '.....xxxhhxxxxxxxxxhhxxx.....',
 '....xwwxx...........xxwwx....',
 '....xwswwxxxxxxxxxxxwwswx....',
 '....xwpwwwswwwwwwwswwwpwx....',
 '....xwwwwwwwwwwwwwwwwwwwx....',
 '...xwwwwwwwwwwwwwwwwwwwwwx...',
 '..xxxwwwwwwwwwwwwwwwwwwwxxx..',
 '.xhhxwwwwxwwwwwwwwwxwwwwxhhx.',
 '.xbhxwwwwxwwwwwwwwwxwwwwxhbx.',
 '.xbhxwwwwxwwwwwwwwwxwwwwxhbx.',
 '.xbhxwwppwwwxwxwxwwwppwwxhbx.',
 '.xhhxswwwwwwwxwxwwwwwwwsxhhx.',
 '..xxxsswwwwwwwwwwwwwwwssxxx..',
 '.....xxsssssssssssssssxx.....',
 '.......xrrrrrrrrrrrrrx.......',
 '......xpppppppppppppppx......',
 '.....xppxpppppxppppxpppx.....',
 '.....xppxppppxyxpppxpppx.....',
 '....xxwwxxppppxpppxxwwxx.....',
 '....xwwwwxxxxxxxxxxwwwwx.....',
 '....xxxxxx........xxxxxx.....'
 ],palette,2)
 for(let [x,m] of [[69,1],[121,-1]]){
 rect(x,53+bob,2,5,'#9bf9f5');rect(x+m,52+bob,1,1,'#dcffff')
 }
 rect(88,36+bob,11,1,'#c697cd')
 if(t%4>3.78)for(let x of [84,104]){rect(x-1,51+bob,4,6,cream);rect(x-2,54+bob,6,2,ink)}

 if(state==='paused'){
 rect(117,27,3,12,cream);rect(123,27,3,12,cream)
 }
 pen.restore()
 if(flight){
 const u=still?.65:Math.min(1,(performance.now()-flight)/320),x=84+48*u,y=38-35*u
 for(let j=1;j<=5;j++)rect(x-j*5,y+7+j*2,3,1,cream)
 sprite(x,y,['.........xxx','......xxxwwx','...xxxwwwwx.','xxxwwwwbwwx.','.xxwwbbwwx..','...xbwwwwx..','...xbxwwx...','...xx.xx....'],palette,2)
 }else if(performance.now()<success){
 sprite(118,17,['.xx.xx.','xppxppx','xpppppx','.xpppx.','..xpx..','...x...'],palette,2)
 }
}
scene();setInterval(()=>{if(!document.hidden && !still)scene()},80)
