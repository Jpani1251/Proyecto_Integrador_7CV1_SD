// CONFIGURACIÓN DINÁMICA DE APIS (Local vs Nginx Gateway en Docker)
const isGateway = window.location.port === '3000' || window.location.port === '80' || window.location.port === '';
const API_USUARIOS = isGateway && (window.location.protocol === 'http:' || window.location.protocol === 'https:')
  ? '/api/usuarios'
  : 'http://127.0.0.1:8081/usuarios';

// ESTADO DE SESIÓN
let currentUser = JSON.parse(localStorage.getItem('hotelcloud_user')) || null;

document.addEventListener('DOMContentLoaded', () => {
  updateUI();
});

// NOTIFICACIONES TOAST
function showToast(message, type = 'info') {
  const container = document.getElementById('toast-container');
  const toast = document.createElement('div');
  toast.className = `toast toast-${type}`;
  toast.textContent = message;
  container.appendChild(toast);

  setTimeout(() => {
    toast.remove();
  }, 3500);
}

// CAMBIAR ENTRE PESTAÑA LOGIN Y REGISTRO
function switchTab(tab) {
  const loginForm = document.getElementById('login-form');
  const registerForm = document.getElementById('register-form');
  const tabLogin = document.getElementById('tab-login');
  const tabRegister = document.getElementById('tab-register');

  if (tab === 'login') {
    loginForm.style.display = 'block';
    registerForm.style.display = 'none';
    tabLogin.classList.add('active');
    tabRegister.classList.remove('active');
  } else {
    loginForm.style.display = 'none';
    registerForm.style.display = 'block';
    tabLogin.classList.remove('active');
    tabRegister.classList.add('active');
  }
}

// ACTUALIZAR INTERFAZ SEGÚN ESTADO DE SESIÓN
function updateUI() {
  const userMenu = document.getElementById('user-menu');
  const authSection = document.getElementById('auth-section');
  const dashboardSection = document.getElementById('dashboard-section');

  if (currentUser) {
    userMenu.style.display = 'flex';
    authSection.style.display = 'none';
    dashboardSection.style.display = 'block';

    const fullName = [currentUser.nombre, currentUser.apellidos].filter(Boolean).join(' ') || currentUser.email;
    document.getElementById('user-name').textContent = fullName;
    document.getElementById('user-role-badge').textContent = currentUser.rol;
    document.getElementById('welcome-title').textContent = `Bienvenido, ${fullName}`;
    document.getElementById('info-id').textContent = currentUser.id_usuario;
    document.getElementById('info-token').textContent = currentUser.token;
  } else {
    userMenu.style.display = 'none';
    authSection.style.display = 'flex';
    dashboardSection.style.display = 'none';
  }
}

// 1. INICIAR SESIÓN (GET /usuarios/login)
async function handleLogin(e) {
  e.preventDefault();
  const email = document.getElementById('login-email').value.trim();
  const password = document.getElementById('login-password').value.trim();

  try {
    const res = await fetch(`${API_USUARIOS}/login?email=${encodeURIComponent(email)}&password=${encodeURIComponent(password)}`);
    const data = await res.json();

    if (!res.ok) {
      throw new Error(data.mensaje || 'Credenciales incorrectas');
    }

    currentUser = {
      id_usuario: data.id_usuario,
      token: data.token,
      rol: data.rol,
      nombre: data.nombre || email.split('@')[0],
      apellidos: data.apellidos || '',
      email: data.email || email
    };

    localStorage.setItem('hotelcloud_user', JSON.stringify(currentUser));
    showToast(`Sesión iniciada como ${currentUser.nombre} (${currentUser.rol})`, 'success');
    updateUI();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// 2. REGISTRAR USUARIO (POST /usuarios/alta_usuario)
// Por seguridad, todo registro público se crea con rol 'huesped'
async function handleRegister(e) {
  e.preventDefault();
  const nombre = document.getElementById('reg-nombre').value.trim();
  const apellidos = document.getElementById('reg-apellidos').value.trim();
  const email = document.getElementById('reg-email').value.trim();
  const password = document.getElementById('reg-password').value.trim();

  try {
    const res = await fetch(`${API_USUARIOS}/alta_usuario`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nombre, apellidos, email, password, rol: 'huesped' })
    });

    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.mensaje || 'Error al registrar usuario');
    }

    showToast('Cuenta creada con éxito. Ahora inicia sesión.', 'success');
    switchTab('login');
    document.getElementById('login-email').value = email;
    document.getElementById('login-password').value = '';
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// 3. VERIFICAR ACCESO / TOKEN (GET /usuarios/verifica_acceso)
async function handleVerifyToken() {
  if (!currentUser) return;

  try {
    const url = `${API_USUARIOS}/verifica_acceso?id_usuario=${currentUser.id_usuario}&token=${encodeURIComponent(currentUser.token)}`;
    const res = await fetch(url);
    const data = await res.json();

    if (res.ok && data.acceso) {
      showToast(`Token válido en BD · Rol: ${data.rol}`, 'success');
    } else {
      showToast('El token ya no es válido. Inicia sesión nuevamente.', 'error');
      handleLogout();
    }
  } catch (err) {
    showToast('Error al verificar token: ' + err.message, 'error');
  }
}

// 4. CERRAR SESIÓN
function handleLogout() {
  localStorage.removeItem('hotelcloud_user');
  currentUser = null;
  updateUI();
  showToast('Has cerrado sesión correctamente.', 'info');
}
