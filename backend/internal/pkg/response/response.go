// Format standar response JSON API
package response

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

// Response adalah format standar semua respons API.
type Response struct {
	Success bool   `json:"success"`
	Message string `json:"message"`
	Data    any    `json:"data,omitempty"`
	Error   any    `json:"error,omitempty"`
}

// Success mengirimkan respons berhasil dengan data.
func Success(c *gin.Context, httpStatus int, message string, data any) {
	c.JSON(httpStatus, Response{
		Success: true,
		Message: message,
		Data:    data,
	})
}

// Error mengirimkan respons error.
func Error(c *gin.Context, httpStatus int, message string, errDetail any) {
	c.JSON(httpStatus, Response{
		Success: false,
		Message: message,
		Error:   errDetail,
	})
}

// OK adalah shortcut untuk Success 200.
func OK(c *gin.Context, message string, data any) {
	Success(c, http.StatusOK, message, data)
}

// Created adalah shortcut untuk Success 201.
func Created(c *gin.Context, message string, data any) {
	Success(c, http.StatusCreated, message, data)
}

// NoContent mengirimkan 204 tanpa body.
func NoContent(c *gin.Context) {
	c.Status(http.StatusNoContent)
}

// BadRequest adalah shortcut untuk Error 400.
func BadRequest(c *gin.Context, message string, errDetail any) {
	Error(c, http.StatusBadRequest, message, errDetail)
}

// Unauthorized adalah shortcut untuk Error 401.
func Unauthorized(c *gin.Context, message string) {
	Error(c, http.StatusUnauthorized, message, nil)
}

// Forbidden adalah shortcut untuk Error 403.
func Forbidden(c *gin.Context, message string) {
	Error(c, http.StatusForbidden, message, nil)
}

// NotFound adalah shortcut untuk Error 404.
func NotFound(c *gin.Context, message string) {
	Error(c, http.StatusNotFound, message, nil)
}

// InternalServerError adalah shortcut untuk Error 500.
func InternalServerError(c *gin.Context, message string) {
	Error(c, http.StatusInternalServerError, message, nil)
}

// TooManyRequests adalah shortcut untuk Error 429.
func TooManyRequests(c *gin.Context, message string) {
	Error(c, http.StatusTooManyRequests, message, nil)
}
