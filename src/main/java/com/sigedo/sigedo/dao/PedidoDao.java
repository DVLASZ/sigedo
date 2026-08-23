package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.Pedido;
import oracle.jdbc.OracleTypes;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.sql.CallableStatement;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

/** Llama PKG_PEDIDO para el ciclo de vida de pedidos. */
@Repository
public class PedidoDao {

    @Autowired
    private JdbcTemplate jdbc;

    /**
     * Llama PKG_PEDIDO.insertar.
     * ORA-20302 si el cliente ya tiene un pedido activo.
     * @return id del nuevo pedido
     */
    public long insertar(Long idCliente) {
        return jdbc.execute(
            "{call PKG_PEDIDO.insertar(?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idCliente);
                cs.registerOutParameter(2, Types.NUMERIC);
                cs.execute();
                return cs.getLong(2);
            }
        );
    }

    /**
     * Llama PKG_PEDIDO.agregar_producto.
     * ORA-20202 si stock insuficiente.
     */
    public void agregarProducto(Long idPedido, Long idProducto, int cantidad) {
        jdbc.execute(
            "{call PKG_PEDIDO.agregar_producto(?,?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idPedido);
                cs.setLong(2, idProducto);
                cs.setInt(3, cantidad);
                cs.execute();
                return null;
            }
        );
    }

    /**
     * Llama PKG_PEDIDO.consultar_todos (admin).
     * Cursor retorna: id_pedido, cliente (alias), ped_estado, valor_total, fecha_solicitud
     */
    public List<Pedido> listarTodos() {
        return jdbc.execute(
            "{call PKG_PEDIDO.consultar_todos(?)}",
            (CallableStatement cs) -> {
                cs.registerOutParameter(1, OracleTypes.CURSOR);
                cs.execute();
                List<Pedido> lista = new ArrayList<>();
                try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                    while (rs != null && rs.next()) lista.add(mapearLista(rs));
                }
                return lista;
            }
        );
    }

    /**
     * Historial de pedidos del cliente con estado de pago incluido.
     * SQL directo — incluye LEFT JOIN a PAGO para mostrar estado_pago en la lista.
     */
    public List<Pedido> porCliente(Long idCliente) {
        return jdbc.query(
            "SELECT P.id_pedido, P.ped_estado, " +
            "       NVL(P.valor_subtotal, 0) AS valor_subtotal, " +
            "       NVL(P.valor_total, 0)    AS valor_total, " +
            "       P.fecha_solicitud, " +
            "       PA.estado_pago " +
            "FROM   PEDIDO P " +
            "LEFT JOIN PAGO PA ON PA.id_pedido = P.id_pedido " +
            "WHERE  P.id_cliente = ? " +
            "ORDER  BY P.fecha_solicitud DESC",
            (rs, rowNum) -> {
                Pedido p = mapearPorCliente(rs);
                p.setEstadoPago(rs.getString("estado_pago")); // null si sin pago
                return p;
            },
            idCliente
        );
    }

    /**
     * Lista pedidos en estado RECIBIDO con SQL directo — para el dropdown de asignar repartidor.
     * No usa el cursor del paquete (más robusto, sin riesgo de ORA-17006).
     */
    public List<Pedido> listarRecibidos() {
        return jdbc.query(
            "SELECT P.id_pedido, P.id_cliente, C.nombre AS cliente, P.ped_estado, " +
            "       NVL(P.valor_total, 0) AS valor_total, P.fecha_solicitud " +
            "FROM PEDIDO P JOIN CLIENTE C ON C.id_cliente = P.id_cliente " +
            "WHERE P.ped_estado = 'RECIBIDO' " +
            "ORDER BY P.fecha_solicitud",
            (rs, rowNum) -> {
                Pedido p = mapearLista(rs);
                p.setIdCliente(rs.getLong("id_cliente"));
                return p;
            }
        );
    }

    /**
     * Obtiene la cabecera de un pedido por ID con sus productos incluidos.
     * valorSubtotal y valorTotal se leen directamente de PEDIDO.
     */
    public Pedido porId(Long idPedido) {
        // 1. Cabecera del pedido
        List<Pedido> result = jdbc.query(
            "SELECT P.id_pedido, C.nombre AS cliente, P.ped_estado, " +
            "       NVL(P.valor_subtotal, 0) AS valor_subtotal, " +
            "       NVL(P.valor_total, 0)    AS valor_total, " +
            "       P.fecha_solicitud " +
            "FROM PEDIDO P JOIN CLIENTE C ON C.id_cliente = P.id_cliente " +
            "WHERE P.id_pedido = ?",
            (rs, rowNum) -> {
                Pedido p = new Pedido();
                p.setIdPedido(rs.getLong("id_pedido"));
                p.setNombreCliente(rs.getString("cliente"));
                p.setPedEstado(rs.getString("ped_estado"));
                p.setValorSubtotal(rs.getBigDecimal("valor_subtotal"));
                p.setValorTotal(rs.getBigDecimal("valor_total"));
                Date fecha = rs.getDate("fecha_solicitud");
                p.setFechaSolicitud(fecha != null ? fecha.toLocalDate() : null);
                return p;
            },
            idPedido
        );
        if (result.isEmpty()) return null;
        Pedido pedido = result.get(0);

        // 2. Líneas de productos del pedido
        List<com.sigedo.sigedo.model.PedidoProducto> productos = jdbc.query(
            "SELECT PP.id_pedido, PP.id_producto, PR.nombre AS nombre_producto, " +
            "       PP.cantidad, PP.precio_captura " +
            "FROM PEDIDO_PRODUCTO PP " +
            "JOIN PRODUCTO PR ON PR.id_producto = PP.id_producto " +
            "WHERE PP.id_pedido = ? " +
            "ORDER BY PR.nombre",
            (rs, rowNum) -> {
                com.sigedo.sigedo.model.PedidoProducto pp = new com.sigedo.sigedo.model.PedidoProducto();
                pp.setIdPedido(rs.getLong("id_pedido"));
                pp.setIdProducto(rs.getLong("id_producto"));
                pp.setNombreProducto(rs.getString("nombre_producto"));
                pp.setCantidad(rs.getInt("cantidad"));
                pp.setPrecioCaptura(rs.getBigDecimal("precio_captura"));
                return pp;
            },
            idPedido
        );
        pedido.setProductos(productos);
        return pedido;
    }

    /**
     * Mapper para consultar_todos y porId.
     * Columnas: id_pedido, cliente (alias para nombre), ped_estado, valor_total, fecha_solicitud
     */
    private Pedido mapearLista(ResultSet rs) throws java.sql.SQLException {
        Pedido p = new Pedido();
        p.setIdPedido(rs.getLong("id_pedido"));
        p.setNombreCliente(rs.getString("cliente"));   // alias en el cursor
        p.setPedEstado(rs.getString("ped_estado"));
        p.setValorTotal(rs.getBigDecimal("valor_total"));
        Date fecha = rs.getDate("fecha_solicitud");
        p.setFechaSolicitud(fecha != null ? fecha.toLocalDate() : null);
        return p;
    }

    /**
     * Mapper para consultar_por_cliente.
     * Columnas: id_pedido, ped_estado, valor_subtotal, valor_total,
     *           fecha_solicitud, num_productos
     */
    private Pedido mapearPorCliente(ResultSet rs) throws java.sql.SQLException {
        Pedido p = new Pedido();
        p.setIdPedido(rs.getLong("id_pedido"));
        p.setPedEstado(rs.getString("ped_estado"));
        p.setValorSubtotal(rs.getBigDecimal("valor_subtotal"));
        p.setValorTotal(rs.getBigDecimal("valor_total"));
        Date fecha = rs.getDate("fecha_solicitud");
        p.setFechaSolicitud(fecha != null ? fecha.toLocalDate() : null);
        return p;
    }
}
