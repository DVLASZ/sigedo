package com.sigedo.sigedo.service;

import com.sigedo.sigedo.dao.ProductoDao;
import com.sigedo.sigedo.model.Producto;
import com.sigedo.sigedo.model.dto.ProductoForm;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class ProductoService {

    @Autowired
    private ProductoDao productoDao;

    public void crear(ProductoForm form) {
        productoDao.insertar(
            form.getNombre(),
            form.getDescripcion(),
            form.getPrecio(),
            form.getDisponibilidad()
        );
    }

    public void actualizar(Long idProducto, ProductoForm form) {
        productoDao.actualizar(
            idProducto,
            form.getNombre(),
            form.getDescripcion(),
            form.getPrecio()
        );
    }

    public void ajustarStock(Long idProducto, int delta) {
        productoDao.ajustarStock(idProducto, delta);
    }

    public List<Producto> catalogo() {
        return productoDao.catalogo();
    }

    /** Todos los productos (activos + inactivos) con stockMinimo y activo — para admin. */
    public List<Producto> listarAdmin() {
        return productoDao.listarAdmin();
    }

    public Producto buscarPorId(Long idProducto) {
        return productoDao.buscarPorId(idProducto);
    }
}
