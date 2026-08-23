package com.sigedo.sigedo.dao;

import com.sigedo.sigedo.model.Producto;
import oracle.jdbc.OracleTypes;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.ResultSet;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

@Repository
public class ProductoDao {

    @Autowired
    private JdbcTemplate jdbc;

    /**
     * Firma: (nombre IN, descripcion IN, precio_unitario IN,
     *         disponibilidad IN, stock_minimo IN DEFAULT 5, p_id_nuevo OUT)
     */
    public void insertar(String nombre, String descripcion,
                         BigDecimal precio, int disponibilidad) {
        jdbc.execute(
            "{call PKG_PRODUCTO.insertar(?,?,?,?,?,?)}",
            (CallableStatement cs) -> {
                cs.setString(1, nombre);
                cs.setString(2, descripcion);
                cs.setBigDecimal(3, precio);
                cs.setInt(4, disponibilidad);
                cs.setInt(5, 5);                           // stock_minimo default = 5
                cs.registerOutParameter(6, Types.NUMERIC); // p_id_nuevo OUT
                cs.execute();
                return null;
            }
        );
    }

    public void actualizar(Long idProducto, String nombre, String descripcion, BigDecimal precio) {
        jdbc.execute(
            "{call PKG_PRODUCTO.actualizar(?,?,?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idProducto);
                cs.setString(2, nombre);
                cs.setString(3, descripcion);
                cs.setBigDecimal(4, precio);
                cs.execute();
                return null;
            }
        );
    }

    public void ajustarStock(Long idProducto, int delta) {
        jdbc.execute(
            "{call PKG_PRODUCTO.ajustar_stock(?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idProducto);
                cs.setInt(2, delta);
                cs.execute();
                return null;
            }
        );
    }

    public List<Producto> catalogo() {
        return jdbc.execute(
            "{call PKG_PRODUCTO.consultar_catalogo(?)}",
            (CallableStatement cs) -> {
                cs.registerOutParameter(1, OracleTypes.CURSOR);
                cs.execute();
                List<Producto> lista = new ArrayList<>();
                try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                    while (rs != null && rs.next()) lista.add(mapear(rs));
                }
                return lista;
            }
        );
    }

    /** Lista TODOS los productos (activos e inactivos) para la vista de admin. */
    public List<Producto> listarAdmin() {
        return jdbc.query(
            "SELECT id_producto, nombre, descripcion, precio_unitario, " +
            "       disponibilidad, stock_minimo, activo " +
            "FROM   PRODUCTO ORDER BY nombre",
            (rs, rowNum) -> {
                Producto p = new Producto();
                p.setIdProducto(rs.getLong("id_producto"));
                p.setNombre(rs.getString("nombre"));
                p.setDescripcion(rs.getString("descripcion"));
                p.setPrecioUnitario(rs.getBigDecimal("precio_unitario"));
                p.setDisponibilidad(rs.getInt("disponibilidad"));
                p.setStockMinimo(rs.getInt("stock_minimo"));
                p.setActivo(rs.getString("activo"));
                return p;
            }
        );
    }

    public Producto buscarPorId(Long idProducto) {
        return jdbc.execute(
            "{call PKG_PRODUCTO.consultar_por_id(?,?)}",
            (CallableStatement cs) -> {
                cs.setLong(1, idProducto);
                cs.registerOutParameter(2, OracleTypes.CURSOR);
                cs.execute();
                try (ResultSet rs = (ResultSet) cs.getObject(2)) {
                    if (rs != null && rs.next()) return mapear(rs);
                }
                return null;
            }
        );
    }

    private Producto mapear(ResultSet rs) throws java.sql.SQLException {
        Producto p = new Producto();
        p.setIdProducto(rs.getLong("id_producto"));
        p.setNombre(rs.getString("nombre"));
        p.setDescripcion(rs.getString("descripcion"));
        p.setPrecioUnitario(rs.getBigDecimal("precio_unitario"));
        p.setDisponibilidad(rs.getInt("disponibilidad"));
        return p;
    }
}
