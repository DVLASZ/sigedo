package com.sigedo.sigedo.service;

import com.sigedo.sigedo.dao.ClienteDao;
import com.sigedo.sigedo.model.Cliente;
import com.sigedo.sigedo.model.dto.RegistroClienteRequest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class ClienteService {

    @Autowired
    private ClienteDao clienteDao;

    @Autowired
    private JdbcTemplate jdbc;

    /**
     * Registra un nuevo cliente y crea automaticamente una DIRECCION_ENTREGA
     * usando la direccion que ingreso en el formulario de registro.
     */
    @Transactional
    public void registrar(RegistroClienteRequest form) {
        Long idCliente = clienteDao.registrar(
            form.getNombre(),
            form.getTelefono(),
            form.getDireccion(),
            form.getUsername(),
            form.getPassword()
        );
        // Auto-crear DIRECCION_ENTREGA para que el admin pueda asignar entregas
        if (idCliente != null && idCliente > 0) {
            String calle   = (form.getDireccion() != null && !form.getDireccion().isBlank())
                             ? form.getDireccion() : "Sin especificar";
            String ciudad  = (form.getCiudad()    != null && !form.getCiudad().isBlank())
                             ? form.getCiudad()    : "Sin especificar";
            jdbc.update(
                "INSERT INTO DIRECCION_ENTREGA " +
                "(id_direccion, id_cliente, calle, ciudad, activa) " +
                "VALUES (SEQ_DIRECCION.NEXTVAL, ?, ?, ?, 'S')",
                idCliente, calle, ciudad
            );
        }
    }

    public void actualizar(Long idCliente, String nombre, String telefono, String direccion) {
        clienteDao.actualizar(idCliente, nombre, telefono, direccion);
    }

    public List<Cliente> listar() {
        return clienteDao.listarTodos();
    }

    public Cliente buscarPorId(Long idCliente) {
        return clienteDao.buscarPorId(idCliente);
    }
}
