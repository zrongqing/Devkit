import { directory, page } from '../../router/menuDefinition'
export default [
  page('home', 'home', '首页', null, 0, [], () => import('./HomeView.vue'), 'home'),
  directory('system.business', '应用管理', null, 80, 'menu'),
  directory('system.management', '系统运维', null, 90, 'settings'),
  directory('system.runtime', '运行配置', 'system.management', 10, 'monitor'),
  directory('system.monitor', '运行监控', 'system.management', 100, 'system'),
  page('system.monitor.status', 'system-status', '运行状态', 'system.monitor', 101, ['system.monitor.view'], () => import('./SystemStatusView.vue'), 'pulse'),
  page('system.settings', 'settings', '基础参数', 'system.runtime', 93, [], () => import('./SettingsView.vue'), 'settings'),
  page('system.about', 'about', '关于 Web', 'system.runtime', 99, [], () => import('./AboutView.vue'), 'info'),
]
