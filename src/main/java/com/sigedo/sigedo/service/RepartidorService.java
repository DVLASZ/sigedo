package com.sigedo.sigedo.service;

import com.sigedo.sigedo.dao.DominioDao;
import com.sigedo.sigedo.dao.RepartidorDao;
import com.sigedo.sigedo.model.Repartidor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class RepartidorService {

    @Autowired
    private RepartidorDao repartidorDao;

    @Autowired
    private DominioDao dominioDao;

    public void registrar(String nombre, String telefono, String tipoVehiculo,
                          String username, String password) {
        repartidorDao.registrar(nombre, telefono, tipoVehiculo, username, password);
    }

    public void actualizar(Long idRepartidor, String nombre, String telefono, String tipoVehiculo) {
        repartidorDao.actualizar(idRepartidor, nombre, telefono, tipoVehiculo);
    }

    public List<Repartidor> listar() {
        return repartidorDao.listarTodos();
    }

    /** Lista todos los repartidores incluyendo fecha_ingreso (query directa, no SP). */
    public List<Repartidor> listarConFecha() {
        return repartidorDao.listarTodosConFecha();
    }

    public Repartidor buscarPorId(Long idRepartidor) {
        return repartidorDao.buscarPorId(idRepartidor);
    }

    public List<Repartidor> disponibles() {
        return repartidorDao.disponibles();
    }

    /** Lista tipos de vehiculo para llenar el select del formulario. */
    public List<String> tiposVehiculo() {
        return dominioDao.tiposVehiculo();
    }
}
