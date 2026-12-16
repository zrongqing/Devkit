import { page } from '../../router/menuDefinition'
export default [page('system.menus', 'system-menus', '菜单管理', 'system.business', 92, ['system.menus.manage'], () => import('./MenuManagementView.vue'), 'menu')]
