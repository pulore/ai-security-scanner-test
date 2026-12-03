import { Link } from "react-router-dom";

const NotFound = () => {
  return (
    <div className="flex min-h-[50vh] flex-col items-center justify-center gap-2">
      <h1 className="text-4xl font-bold">404</h1>
      <p className="text-muted-foreground">Oops! Page not found</p>
      <Link to="/" className="text-primary underline">
        Return to Home
      </Link>
    </div>
  );
};

export default NotFound;
