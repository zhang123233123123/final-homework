import { createApp } from 'vue'
import { createPinia } from 'pinia'
import router from './router'
import App from './App.vue'
// AntDV 4.x 使用 reset.css 替代 antd.css
import 'ant-design-vue/dist/reset.css'

import './style.css'

const app = createApp(App)

app.use(createPinia())
app.use(router)

app.mount('#app')
