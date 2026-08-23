package com.sigedo.sigedo.service;

import com.sigedo.sigedo.dao.PedidoDao;
import com.sigedo.sigedo.model.Pedido;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class PedidoService {

    @Autowired
    private PedidoDao pedidoDao;

    /**
     * Crea un pedido con todos sus productos.
     * El trigger TRG_PEDIDO_TOTAL calcula el valor_total automaticamente.
     * @return id del nuevo pedido
     */
    public long crearPedido(Long idCliente, List<Long> idProductos, List<Integer> cantidades) {
        long idPedido = pedidoDao.insertar(idCliente);
        for (int i = 0; i < idProductos.size(); i++) {
            pedidoDao.agregarProducto(idPedido, idProductos.get(i), cantidades.get(i));
        }
        return idPedido;
    }

    public List<Pedido> listarTodos() {
        return pedidoDao.listarTodos();
    }

    /** Solo pedidos RECIBIDOS — para el dropdown de asignar repartidor. */
    public List<Pedido> listarRecibidos() {
        return pedidoDao.listarRecibidos();
    }

    public List<Pedido> historialCliente(Long idCliente) {
        return pedidoDao.porCliente(idCliente);
    }

    public Pedido detalle(Long idPedido) {
        return pedidoDao.porId(idPedido);
    }
}
