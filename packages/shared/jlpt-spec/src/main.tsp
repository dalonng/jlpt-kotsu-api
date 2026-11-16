import "@typespec/json-schema";
import "@typespec/openapi3";
import "./common/scalars.tsp";
import "./common/enums.tsp";
import "./modules/materials/index.tsp";
import "./modules/exams/index.tsp";

@service(#{ title: "JLPT Domain Models" })
namespace JLPT;
