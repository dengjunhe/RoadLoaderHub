// Read the saved colour before the first paint. The header stays dark in both modes.
{
  const root=document.documentElement
  const key='rl-hub-theme'
  try{
    if(localStorage.getItem(key)==='light')root.dataset.theme='light'
  }catch{}
  document.addEventListener('DOMContentLoaded',()=>{
    const button=document.getElementById('theme')
    function update(){
      const light=root.dataset.theme==='light'
      button.setAttribute('aria-pressed',String(light))
      button.title=light?'切换深色模式':'切换浅色模式'
    }
    button.hidden=false
    update()
    button.onclick=()=>{
      root.dataset.theme=root.dataset.theme==='light'?'dark':'light'
      update()
      try{localStorage.setItem(key,root.dataset.theme)}catch{}
    }
  })
}
