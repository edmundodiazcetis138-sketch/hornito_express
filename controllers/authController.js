const Usuario = require('../models/Usuarios');
const jwt = require('jsonwebtoken');

const authController = {
    // Registrar nuevo usuario
    async register(req, res) {
        try {
            const { email, password, tipo_usuario } = req.body;

            // Validaciones básicas
            if (!email || !password) {
                return res.status(400).json({
                    success: false,
                    message: 'Email y contraseña son requeridos'
                });
            }

            if (password.length < 6) {
                return res.status(400).json({
                    success: false,
                    message: 'La contraseña debe tener al menos 6 caracteres'
                });
            }

            // Verificar si el usuario ya existe
            const existingUser = await Usuario.findByEmail(email);
            if (existingUser) {
                return res.status(400).json({
                    success: false,
                    message: 'El email ya está registrado'
                });
            }

            // Crear usuario
            const userId = await Usuario.create({
                email,
                password,
                tipo_usuario
            });

            res.status(201).json({
                success: true,
                message: 'Usuario registrado exitosamente',
                data: { id_usuario: userId }
            });
        } catch (error) {
            console.error('Error en registro:', error);
            res.status(500).json({
                success: false,
                message: 'Error al registrar usuario',
                error: error.message
            });
        }
    },

    // Iniciar sesión
    async login(req, res) {
        try {
            const { email, password } = req.body;

            if (!email || !password) {
                return res.status(400).json({
                    success: false,
                    message: 'Email y contraseña son requeridos'
                });
            }

            // Buscar usuario
            const user = await Usuario.findByEmail(email);
            if (!user) {
                return res.status(401).json({
                    success: false,
                    message: 'Credenciales inválidas'
                });
            }

            // Validar contraseña
            const valid = await Usuario.comparePassword(password, user.password_hash);
            if (!valid) {
                return res.status(401).json({
                    success: false,
                    message: 'Credenciales inválidas'
                });
            }

            await Usuario.updateLastLogin(user.id_usuario);

            // Crear token
            const token = jwt.sign(
                {
                    id: user.id_usuario,
                    email: user.email,
                    tipo_usuario: user.tipo_usuario
                },
                process.env.JWT_SECRET,
                { expiresIn: '24h' }
            );

            res.json({
                success: true,
                message: 'Login exitoso',
                data: {
                    token,
                    user: {
                        id: user.id_usuario,
                        email: user.email,
                        tipo_usuario: user.tipo_usuario
                    }
                }
            });
        } catch (error) {
            console.error('Error en login:', error);
            res.status(500).json({
                success: false,
                message: 'Error al iniciar sesión',
                error: error.message
            });
        }
    },

    // Obtener usuario actual
    async getMe(req, res) {
        try {
            const user = await Usuario.findById(req.user.id);

            if (!user) {
                return res.status(404).json({
                    success: false,
                    message: 'Usuario no encontrado'
                });
            }

            res.json({
                success: true,
                data: {
                    id: user.id_usuario,
                    email: user.email,
                    tipo_usuario: user.tipo_usuario,
                    fecha_registro: user.fecha_registro,
                    ultimo_acceso: user.ultimo_acceso
                }
            });
        } catch (error) {
            console.error('Error en getMe:', error);
            res.status(500).json({
                success: false,
                message: 'Error al obtener información del usuario',
                error: error.message
            });
        }
    }
};

module.exports = authController;
