// Validasi input menggunakan go-playground/validator
package validator

import (
	"fmt"
	"strings"

	"github.com/go-playground/validator/v10"
)

var validate = validator.New()

// Get mengembalikan instance validator global.
func Get() *validator.Validate {
	return validate
}

// ValidateStruct memvalidasi struct dan mengembalikan pesan error dalam bahasa yang mudah dipahami.
func ValidateStruct(s any) error {
	if err := validate.Struct(s); err != nil {
		if valErrs, ok := err.(validator.ValidationErrors); ok {
			var errMsgs []string
			for _, fe := range valErrs {
				errMsgs = append(errMsgs, fmt.Sprintf("bidang '%s' tidak valid (%s)", fe.Field(), fe.Tag()))
			}
			return fmt.Errorf("%s", strings.Join(errMsgs, ", "))
		}
		return err
	}
	return nil
}
